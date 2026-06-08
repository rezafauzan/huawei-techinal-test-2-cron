# Automation Testing Cron Job

Dokumentasi ini menjelaskan cara membuat automation testing menggunakan **cron job** untuk:

1. Melakukan collect data dari REST API sebanyak 3 kali sehari.
2. Menyimpan hasil collect data ke path `/home/cron` dalam format CSV.
3. Menghapus file hasil collect data yang sudah berumur lebih dari 1 bulan secara otomatis.

Automation ini dibuat untuk environment **Linux** karena menggunakan `crontab`, `bash`, `curl`, dan path `/home/cron`.

## Requirement

Pastikan server Linux sudah memiliki tools berikut:

* Linux OS, misalnya Ubuntu/Debian/CentOS/RHEL/Rocky Linux
* Bash
* Cron atau cronie
* curl
* Python 3
* Aplikasi REST API sudah berjalan

Endpoint API yang digunakan:

```txt
GET http://localhost:8888/users
```

## Struktur File

Minimal terdapat 2 file script:

```txt
/usr/local/bin/collect_users.sh
/usr/local/bin/cleanup_cron_data.sh
```

Path output hasil collect data:

```txt
/home/cron
```

Contoh hasil file collect data:

```txt
/home/cron/cron_12192024_15.00.csv
```

## Instalasi

### Ubuntu/Debian

```bash
sudo apt update
sudo apt install -y cron curl python3
sudo systemctl enable cron
sudo systemctl start cron
sudo systemctl status cron
```

### CentOS/RHEL/Rocky Linux/AlmaLinux

```bash
sudo yum install -y cronie curl python3
sudo systemctl enable crond
sudo systemctl start crond
sudo systemctl status crond
```

Buat folder output:

```bash
sudo mkdir -p /home/cron
sudo chmod 755 /home/cron
```

## Script Collect Data

Buat file:

```bash
sudo nano /usr/local/bin/collect_users.sh
```

Isi file:

```bash
#!/bin/bash

set -euo pipefail

export TZ="Asia/Jakarta"

BASE_URL="http://localhost:8888"
ENDPOINT="/users"
OUTPUT_DIR="/home/cron"

DATE_PART=$(date +"%m%d%Y")
HOUR_PART=$(date +"%H.00")
OUTPUT_FILE="${OUTPUT_DIR}/cron_${DATE_PART}_${HOUR_PART}.csv"
TEMP_JSON="/tmp/cron_collect_users_${DATE_PART}_${HOUR_PART}.json"
LOG_FILE="${OUTPUT_DIR}/automation.log"

mkdir -p "$OUTPUT_DIR"

HTTP_CODE=$(curl -sS -w "%{http_code}" \
  -o "$TEMP_JSON" \
  "${BASE_URL}${ENDPOINT}")

if [ "$HTTP_CODE" != "200" ]; then
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: API returned HTTP $HTTP_CODE" >> "$LOG_FILE"
  rm -f "$TEMP_JSON"
  exit 1
fi

python3 <<PYTHON
import json
import csv

temp_json = "$TEMP_JSON"
output_file = "$OUTPUT_FILE"

with open(temp_json, "r", encoding="utf-8") as f:
    payload = json.load(f)

if not payload.get("success"):
    raise Exception("API response success=false")

rows = payload.get("result", [])

fieldnames = ["id", "first_name", "last_name", "email", "address", "phone"]

with open(output_file, "w", newline="", encoding="utf-8") as csvfile:
    writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
    writer.writeheader()

    for row in rows:
        writer.writerow({
            "id": row.get("id", ""),
            "first_name": row.get("first_name", ""),
            "last_name": row.get("last_name", ""),
            "email": row.get("email", ""),
            "address": row.get("address", ""),
            "phone": row.get("phone", "")
        })
PYTHON

rm -f "$TEMP_JSON"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] SUCCESS: collected data to $OUTPUT_FILE" >> "$LOG_FILE"
```

Beri permission:

```bash
sudo chmod +x /usr/local/bin/collect_users.sh
```

## Script Data Cleansing

Buat file:

```bash
sudo nano /usr/local/bin/cleanup_cron_data.sh
```

Isi file:

```bash
#!/bin/bash

set -euo pipefail

export TZ="Asia/Jakarta"

OUTPUT_DIR="/home/cron"
LOG_FILE="${OUTPUT_DIR}/automation.log"

mkdir -p "$OUTPUT_DIR"

find "$OUTPUT_DIR" \
  -type f \
  -name "cron_*.csv" \
  -mtime +30 \
  -print \
  -delete >> "$LOG_FILE" 2>&1

echo "[$(date '+%Y-%m-%d %H:%M:%S')] SUCCESS: cleanup completed" >> "$LOG_FILE"
```

Beri permission:

```bash
sudo chmod +x /usr/local/bin/cleanup_cron_data.sh
```

## Menjalankan Manual

Pastikan API sudah berjalan:

```bash
npm start
```

atau:

```bash
npm run dev
```

Test endpoint:

```bash
curl http://localhost:8888/users
```

Jalankan collect manual:

```bash
/usr/local/bin/collect_users.sh
```

Cek hasil:

```bash
ls -lah /home/cron
cat /home/cron/automation.log
```

## Menjalankan di Crontab

Edit crontab:

```bash
crontab -e
```

Tambahkan:

```cron
CRON_TZ=Asia/Jakarta

# Collect data 3 kali sehari: 08.00 WIB, 12.00 WIB, dan 15.00 WIB
0 8,12,15 * * * /usr/local/bin/collect_users.sh

# Data cleansing otomatis setiap hari pukul 00.30 WIB
30 0 * * * /usr/local/bin/cleanup_cron_data.sh
```

Cek crontab:

```bash
crontab -l
```

## Output File

Setiap cron collect berjalan, file CSV akan dibuat di:

```txt
/home/cron
```

Dengan format:

```txt
cron_{MMDDYYYY}_{HH.00}.csv
```

Contoh:

```txt
cron_12192024_08.00.csv
cron_12192024_12.00.csv
cron_12192024_15.00.csv
```

## Validasi Pengujian

Validasi collect:

```bash
/usr/local/bin/collect_users.sh
ls -lah /home/cron
cat /home/cron/automation.log
```

Validasi cleanup:

```bash
sudo touch -d "40 days ago" /home/cron/cron_test_old.csv
/usr/local/bin/cleanup_cron_data.sh
ls -lah /home/cron/cron_test_old.csv
```

Validasi crontab:

```bash
crontab -l
```

## Kesimpulan

Automation ini memiliki 2 script utama:

1. `collect_users.sh` untuk collect data dari API dan menyimpan hasil ke CSV.
2. `cleanup_cron_data.sh` untuk menghapus file CSV yang sudah lebih dari 30 hari.

Crontab menjalankan collect data 3 kali sehari pada pukul 08.00, 12.00, dan 15.00 WIB, serta menjalankan data cleansing setiap hari pukul 00.30 WIB.