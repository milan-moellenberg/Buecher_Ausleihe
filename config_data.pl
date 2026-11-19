Konfigurationsdatei nginx:
sudo nano /etc/nginx/sites-available/ausleihe.conf
test: sudo nginx -t


# 1. HTTP-Server (Port 80): Leitet alle Anfragen automatisch auf HTTPS um
server {
    listen 80;
    server_name _;
    return 301 https://$host$request_uri;
}

# 2. HTTPS-Server (Port 443): Verarbeitet den verschlüsselten Datenverkehr
server {
    listen 443 ssl;
    server_name _;

    # SSL-Zertifikate einbinden
    ssl_certificate /etc/nginx/ssl/nginx.crt;
    ssl_certificate_key /etc/nginx/ssl/nginx.key;

    # SSL-Einstellungen für bessere Sicherheit
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;

    # Frontend: Statische Vue.js-Dateien
    location / {
        root /home/milan/Buecher_Ausleihe/frontend/dist;
        index index.html;
        try_files $uri $uri/ /index.html;
    }

    # Backend: API-Anfragen an FastAPI
    location /api/ {
        proxy_pass http://127.0.0.1:8000/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https; # Auf https setzen!
        proxy_set_header X-Forwarded-Prefix /api;
    }

    # Backend: Statische Dateien (z. B. QR-Codes)
    location /static/ {
        alias /home/milan/Buecher_Ausleihe/backend/static/;
        expires 30d;
        add_header Cache-Control "public, no-transform";
    }
}






Service-Datei für Systemd:
sudo nano /etc/systemd/system/ausleihe-backend.service



[Unit]
Description=FastAPI Backend for Book Crate Rental System
After=network.target postgresql.service

[Service]
User=milan
WorkingDirectory=/home/milan/Buecher_Ausleihe/backend/
ExecStart=/home/milan/Buecher_Ausleihe/backend/venv/bin/uvicorn main:app --host 127.0.0.1 --port 8000
Restart=always
RestartSec=5
Environment="PATH=/home/milan/Buecher_Ausleihe/backend/venv/bin"

[Install]
WantedBy=multi-user.target