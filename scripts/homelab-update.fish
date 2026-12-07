#!/usr/bin/env fish
# Homelab update: move the PostgreSQL data directory to the major version the
# flake config selects. NixOS keeps one data directory per major version, so a
# package switch alone would start an empty database.

set -l host (hostname -s)
set -l cfg .#nixosConfigurations.$host.config.services.postgresql
set -l new_pkg (nix eval --raw $cfg.package.outPath; or exit 1)
set -l new_bin $new_pkg/bin
set -l new_data (nix eval --raw $cfg.dataDir; or exit 1)
set -l superuser (nix eval --raw $cfg.superUser; or exit 1)

set -l old_data (string replace -r '.*PGDATA=([^ "]+).*' '$1' -- (systemctl show -p Environment --value postgresql.service))
set -l old_bin (dirname (string match -r '/nix/store/[^ "]+/bin/postgres' -- (systemctl show -p ExecStart --value postgresql.service)))
set -l state_dir (dirname $old_data)

string match -qr '^/var/lib/postgresql/[0-9]+$' -- $old_data; or begin
    echo "cannot read PGDATA from postgresql.service: '$old_data'"
    exit 1
end
string match -qr '^/nix/store/.*/bin$' -- $old_bin; or begin
    echo "cannot read the running postgres binary from postgresql.service: '$old_bin'"
    exit 1
end

if test "$old_data" = "$new_data"
    echo "data directory already at $new_data, nothing to do"
    exit 0
end
if sudo test -e $new_data
    if sudo test -e $new_data/PG_VERSION
        echo "$new_data already holds a cluster; remove it first or fix services.postgresql.dataDir"
        exit 1
    end
    echo "removing leftover $new_data (no PG_VERSION)"
    sudo rm -rf $new_data
end

echo "upgrading $old_data -> $new_data"
sudo systemctl stop gradient-server.service gradient-worker.service postgresql.service; or exit 1

set -l backup $state_dir/pg(basename $old_data)-backup-(date +%F).tar.gz
sudo tar -C $state_dir -czf $backup (basename $old_data); or exit 1
echo "backup: $backup"

# pg_upgrade and the reads below start the old cluster outside systemd, so the
# NixOS symlinked config has to go for this run.
if not sudo test -e $old_data/postgresql.conf.nixos-bak
    sudo -u postgres mv $old_data/postgresql.conf $old_data/postgresql.conf.nixos-bak
end
sudo -u postgres touch $old_data/postgresql.conf

# Read the real locale, encoding and checksum setting from the running server.
# pg_controldata of PostgreSQL 18 no longer prints them.
sudo -u postgres $old_bin/pg_ctl -D $old_data -w \
    -o "-c listen_addresses= -c unix_socket_directories=$state_dir" -l /tmp/pg-old.log start; or begin
    echo "cannot start $old_data, log:"
    cat /tmp/pg-old.log
    exit 1
end

set -l q "sudo -u postgres $old_bin/psql -h $state_dir -U $superuser -d template1 -Atc"
set -l enc (eval $q '"select pg_encoding_to_char(encoding) from pg_database where datname = current_database()"')
set -l collate (eval $q '"select datcollate from pg_database where datname = current_database()"')
set -l ctype (eval $q '"select datctype from pg_database where datname = current_database()"')
set -l provider (eval $q '"select coalesce(datlocprovider, chr(45)) from pg_database where datname = current_database()"')
set -l locale (eval $q '"select coalesce(datlocale, chr(45)) from pg_database where datname = current_database()"')
set -l checksums (eval $q '"show data_checksums"')
echo "databases in $old_data:"
eval $q '"select datname, pg_encoding_to_char(encoding), datcollate, datctype from pg_database order by 1"'
sudo -u postgres $old_bin/pg_ctl -D $old_data -w stop; or echo "warning: could not stop $old_data"

if test -z "$enc" -o -z "$collate" -o -z "$ctype"
    echo "cannot read locale/encoding of $old_data (encoding='$enc' collate='$collate' ctype='$ctype')"
    exit 1
end
echo "template1: encoding=$enc collate=$collate ctype=$ctype provider=$provider locale=$locale checksums=$checksums"

set -l initdb_args -U $superuser --encoding=$enc
if test "$provider" = i
    set -a initdb_args --locale-provider=icu --icu-locale=$locale
else if test "$provider" = b
    set -a initdb_args --locale-provider=builtin --builtin-locale=$locale
else
    set -a initdb_args --lc-collate=$collate --lc-ctype=$ctype
end
if test "$checksums" = on
    set -a initdb_args --data-checksums
end

sudo -u postgres $new_bin/initdb -D $new_data $initdb_args; or exit 1

sudo -u postgres env -C $state_dir $new_bin/pg_upgrade \
    --old-bindir $old_bin --new-bindir $new_bin \
    --old-datadir $old_data --new-datadir $new_data \
    --username $superuser; or exit 1

echo "pg_upgrade finished. Next: just switch $host"
echo "Once the new database works, remove $old_data and $backup"
