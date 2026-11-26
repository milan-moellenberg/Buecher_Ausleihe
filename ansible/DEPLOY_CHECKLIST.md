# Deployment Checkliste

**Checkliste** zusätzlich zum Ansible-Playbook:

- [ ] VirtualBox & Ubuntu Server einrichten
  - [ ] VirtualBox 7.2.20 installiert & Ubuntu Server 26.04.1 LTS ISO heruntergeladen
  - [ ] VM erstellt (min. 2–4 GB RAM, 20 GB Disk, Netzwerk -> Adapter 1, Netzwerkadapter aktivieren, Brücke)
  - [ ] VM starten, Install Ubuntu Server (entire disk)
    - [ ] SSH Setup: Install OpenSSH server aktivieren (nachträglich: sudo apt update && sudo apt install -y openssh-server)
    - [ ] Snap-Pakete wie Docker überspringen (Playbook übernimmt)
  - [ ] In der VirtualBox-Konsole einloggen und IP prüfen: `ip a`
- [ ] Ansible installieren & Git-Repo klonen
  - [ ] `sudo apt update && sudo apt install -y ansible git`
  - [ ] `ansible --version`
  - [ ] `git clone https://github.com/milan-moellenberg/Buecher_Ausleihe.git ~/Buecher_Ausleihe`
- [ ] Erster Playbook-Lauf (installiert Pakete, Repo, venv, Frontend-Build, SSL, Systemd & Nginx)
  - [ ] `cd ~/Buecher_Ausleihe/ansible`
  - [ ] `ansible-playbook -i hosts.ini deploy.yml -K`
- [ ] Datenbank/Benutzer einmalig manuell anlegen (DB-Name, User & Passwort passend zur `.env`)
  - [ ] `sudo -u postgres psql`
  - [ ] `CREATE USER mein_db_user WITH PASSWORD 'mein_sicheres_passwort';`
  - [ ] `CREATE DATABASE meine_db OWNER mein_db_user;`
  - [ ] `\q`
- [ ] `.env`-Datei im Backend anlegen & absichern
  - [ ] Datei `/opt/buecher_ausleihe/backend/.env` erstellen
  - [ ] `cd /opt/buecher_ausleihe/backend && chmod 600 .env`
  - [ ] Verification: `ls -la /opt/buecher_ausleihe/backend/.env` zeigt `-rw-------` und `psql -U mein_db_user -d meine_db -h localhost` funktioniert
- [ ] Datenbanktabellen initialisieren (Nur als Fallback, sollte über Playbook erledigt worden sein)
  - [ ] `cd /opt/buecher_ausleihe/backend && /opt/buecher_ausleihe/backend/venv/bin/python init_db.py`
- [ ] Zweiter Playbook-Lauf (lädt Konfigurationen & startet Backend sauber mit fertiger DB)
  - [ ] `cd ~/Buecher_Ausleihe/ansible`
  - [ ] `ansible-playbook -i hosts.ini deploy.yml -K`
- [ ] Test:
  - [ ] `systemctl status ausleihe-backend` -> `active (running)`
  - [ ] `sudo nginx -t` -> `syntax is ok` / `test is successful`