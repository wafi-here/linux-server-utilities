#!/bin/bash

# Fungsi untuk menampilkan panduan penggunaan
show_help() {
    echo "====================================================="
    echo "           Database Management Script                "
    echo "====================================================="
    echo "Penggunaan:"
    echo "  $0 [opsi] [argumen...]"
    echo ""
    echo "Opsi Setup dari LKPD (Hanya Database):"
    echo "  --setup-db                : Menjalankan instalasi MariaDB, UFW, dan setup default dari LKPD."
    echo ""
    echo "Opsi Manipulasi Database & Tabel:"
    echo "  --create-db <dbname>      : Membuat database baru."
    echo "  --drop-db <dbname>        : Menghapus database."
    echo "  --create-table <db> <tbl> <columns> : Membuat tabel baru. (Contoh: --create-table my_db users \"id INT, nama VARCHAR(50)\")"
    echo "  --insert-data <db> <tbl> <values>   : Menambahkan data. (Contoh: --insert-data my_db users \"1, 'Budi'\")"
    echo "  --delete-data <db> <tbl> <cond>     : Menghapus data. (Contoh: --delete-data my_db users \"id=1\")"
    echo ""
    echo "Opsi Profile & User Database:"
    echo "  --create-user <user> <pass>         : Membuat user database baru dengan akses remote."
    echo "  --change-password <user> <newpass>  : Mengubah password user database."
    echo "====================================================="
}

# Fungsi setup database sesuai instruksi LKPD (tanpa web server)
setup_db() {
    echo "Memulai instalasi Database Server (MariaDB)..."
    sudo apt update
    sudo apt install -y mariadb-server

    echo "Membuat database dan user default (db_perusahaan, admin_db)..."
    sudo mysql -u root -e "CREATE DATABASE IF NOT EXISTS db_perusahaan;"
    sudo mysql -u root -e "CREATE USER IF NOT EXISTS 'admin_db'@'%' IDENTIFIED BY 'rahasia123';"
    sudo mysql -u root -e "GRANT ALL PRIVILEGES ON db_perusahaan.* TO 'admin_db'@'%';"
    sudo mysql -u root -e "FLUSH PRIVILEGES;"

    echo "Mengonfigurasi bind-address agar MariaDB dapat diakses secara remote..."
    sudo sed -i 's/bind-address\s*=\s*127\.0\.0\.1/bind-address = 0.0.0.0/' /etc/mysql/mariadb.conf.d/50-server.cnf

    echo "Mengonfigurasi Firewall (UFW)..."
    sudo ufw allow OpenSSH
    sudo ufw allow 3306/tcp
    sudo ufw --force enable

    echo "Me-restart layanan MariaDB..."
    sudo systemctl restart mariadb
    echo "Setup Database selesai!"
}

# Fungsi manipulasi database, tabel, dan user
execute_sql() {
    sudo mysql -u root -e "$1"
}

# Parsing Argumen Dinamis
if [ $# -eq 0 ]; then
    show_help
    exit 1
fi

case "$1" in
    --setup-db)
        setup_db
        ;;
    --create-db)
        if [ -z "$2" ]; then echo "Error: Nama database dibutuhkan."; exit 1; fi
        execute_sql "CREATE DATABASE $2;"
        echo "Database $2 berhasil dibuat."
        ;;
    --drop-db)
        if [ -z "$2" ]; then echo "Error: Nama database dibutuhkan."; exit 1; fi
        execute_sql "DROP DATABASE $2;"
        echo "Database $2 berhasil dihapus."
        ;;
    --create-table)
        if [ -z "$4" ]; then echo "Error: Argumen kurang. Gunakan: <db> <tbl> <columns>"; exit 1; fi
        execute_sql "USE $2; CREATE TABLE $3 ($4);"
        echo "Tabel $3 berhasil dibuat di database $2."
        ;;
    --insert-data)
        if [ -z "$4" ]; then echo "Error: Argumen kurang. Gunakan: <db> <tbl> <values>"; exit 1; fi
        execute_sql "USE $2; INSERT INTO $3 VALUES ($4);"
        echo "Data berhasil dimasukkan ke tabel $3."
        ;;
    --delete-data)
        if [ -z "$4" ]; then echo "Error: Argumen kurang. Gunakan: <db> <tbl> <condition>"; exit 1; fi
        execute_sql "USE $2; DELETE FROM $3 WHERE $4;"
        echo "Data berhasil dihapus dari tabel $3 dengan kondisi $4."
        ;;
    --create-user)
        if [ -z "$3" ]; then echo "Error: Argumen kurang. Gunakan: <user> <password>"; exit 1; fi
        execute_sql "CREATE USER '$2'@'%' IDENTIFIED BY '$3';"
        execute_sql "GRANT ALL PRIVILEGES ON *.* TO '$2'@'%';"
        execute_sql "FLUSH PRIVILEGES;"
        echo "User $2 berhasil dibuat dengan akses penuh secara remote."
        ;;
    --change-password)
        if [ -z "$3" ]; then echo "Error: Argumen kurang. Gunakan: <user> <newpassword>"; exit 1; fi
        execute_sql "ALTER USER '$2'@'%' IDENTIFIED BY '$3';"
        execute_sql "FLUSH PRIVILEGES;"
        echo "Password untuk user $2 berhasil diubah."
        ;;
    -h|--help)
        show_help
        ;;
    *)
        echo "Opsi tidak valid: $1"
        show_help
        exit 1
        ;;
esac
