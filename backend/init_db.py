from database import Base, engine, SessionLocal
import models
from models import User, Kiste, Ausleihe, AusleihStatus

def init_and_seed():
    print("Initialisiere Datenbank-Tabellen...")
    # Erstellt Tabellen, falls sie noch nicht existieren (löscht keine bestehenden Daten)
    Base.metadata.create_all(bind=engine)

    db = SessionLocal()
    try: 
        # Prüfen, ob bereits Benutzer existieren (verhindert Mehrfach-Seeding)
        existing_users = db.query(User).count()
        if existing_users > 0:
            print("Datenbank enthält bereits Daten. Seeding wird übersprungen.")
            return

        print("Befülle Datenbank mit Initialdaten...")

        # Start-User
        user1 = User(short_name="SMO", rolle="Lehrkraft")

        # Default-Kiste (mit explizitem is_inaktiv=False)
        kiste1 = Kiste(
            qr_code_id="KISTE-872EEB58", 
            titel="Womit alles begann", 
            kategorie="Deutsch 1. Klasse", 
            beschreibung="Diese Kiste dient als Beispiel und kann vom Admin auf eine echte Kiste umgestellt werden.",
            is_inaktiv=False
        )

        # In Session einfügen und speichern
        db.add_all([user1, kiste1])
        db.commit() 

        print("Datenbank erfolgreich initialisiert und befüllt!")

    except Exception as e:
        db.rollback()
        print(f"Fehler beim Seeding der Datenbank: {e}")
    finally:
        db.close()

if __name__ == "__main__":
    init_and_seed()