# Deployment Checkliste

**Checkliste** zusätzlich zum Ansible-Playbook:

- [ ] VirtualBox & Ubuntu Server einrichten
  - [ ] VirtualBox 7.2.20 installiert & Ubuntu Server 26.04.1 LTS ISO heruntergeladen
  - [ ] VM erstellt (min. 2–4 GB RAM, 20 GB Disk, Netzwerk -> Adapter 1, Netzwerkadapter aktivieren, Brücke)
  - [ ] VM starten, Install Ubuntu Server (entire disk)
    - [ ] SSH Setup: Install OpenSSH server aktivieren 
      - [ ] nachträglich: sudo apt update && sudo apt install -y openssh-server
      - [ ] sudo systemctl enable --now ssh
      - [ ] ssh mein_benutzername@IP_DER_VM
    - [ ] Snap-Pakete wie Docker überspringen (Playbook übernimmt)
  - [ ] In der VirtualBox-Konsole einloggen und IP prüfen: `ip a`
- [ ] Ansible installieren & Git-Repo klonen
  - [ ] `sudo apt update && sudo apt install -y ansible git`
  - [ ] `ansible --version`
  - [ ] `git clone https://github.com/milan-moellenberg/Buecher_Ausleihe.git /opt/Buecher_Ausleihe`
- [ ] Erster Playbook-Lauf (installiert Pakete, Repo, venv, Frontend-Build, SSL, Systemd & Nginx)
  - [ ] `cd /opt/Buecher_Ausleihe/ansible`
  - [ ] `ansible-playbook -i hosts.ini deploy.yml --syntax-check`
  - [ ] `sudo ansible-playbook -i hosts.ini deploy.yml`
- [ ] Datenbank/Benutzer einmalig manuell anlegen (DB-Name, User & Passwort passend zur `.env`)
  - [ ] `sudo -u postgres psql`
  - [ ] `CREATE USER ausleihe_user WITH PASSWORD 'mein_sicheres_passwort';`
  - [ ] `CREATE DATABASE ausleihe_db OWNER ausleihe_user;`
  - [ ] `\q`
- [ ] `.env`-Datei im Backend anlegen & absichern
  - [ ] Datei `/opt/Buecher_Ausleihe/backend/.env` erstellen: `cp .env.example .env`
  - [ ] ANPASSEN!
  - [ ] `chmod 600 .env`
  - [ ] Verification: `ls -la /opt/Buecher_Ausleihe/backend/.env` zeigt `-rw-------` und `psql -U ausleihe_user -d ausleihe_db -h localhost` funktioniert
- [ ] Datenbanktabellen initialisieren (Nur als Fallback, sollte über Playbook erledigt worden sein)
  - [ ] `cd /opt/Buecher_Ausleihe/backend && /opt/Buecher_Ausleihe/backend/venv/bin/python init_db.py`
- [ ] Zweiter Playbook-Lauf (lädt Konfigurationen & startet Backend sauber mit fertiger DB)
  - [ ] `cd /opt/Buecher_Ausleihe/ansible`
  - [ ] `sudo ansible-playbook -i hosts.ini deploy.yml`
- [ ] Test:
  - [ ] `systemctl status ausleihe-backend` -> `active (running)`
  - [ ] `sudo nginx -t` -> `syntax is ok` / `test is successful`