# Corruption Simulator | Opening and sign-in

Watch Docs/Previews/Opening.mp4 or open project.godot in Godot 4.7.2 and press F5. The two title buttons lead to registration and login. Both end at an account screen with a logout button. Esc returns from a form. There is no lobby or gameplay in this build.

## Local sign-in

When the local service is already running, open the Godot project directly. Otherwise start the service from the project folder and keep its terminal open while testing.

```powershell
python Backend/Service/local.py
```

For another Windows PC install Python 3.12 and the dependencies with `python -m pip install -r Backend/Service/requirements.txt`. Set MYSQL_HOME to the extracted MySQL 8.4 folder containing bin/mysqld.exe. On the original PC the launcher looks for the portable copy in the user's temporary csc370-test folder. If Windows clears it, set MYSQL_HOME to a new copy.

The service creates a private instance on 127.0.0.1 port 33470 with only the three tables in Backend/Database/Accounts.sql. Use a fresh database for this script. It stands alone from the earlier course schema. Wait for the service on port 33700 before registering. Use a test email, 3–16 letters or digits for the username, and 10 or more characters for the password. Sign back in with the username. Registration creates a player. An existing admin account uses the same form. The form cannot grant admin privileges.

## How it works

* Start.gd builds the forms and sends a request to the local service. Pop.gd handles button entrances, hover and press feedback. Logo.gd controls the separate title movement, shine and sparkles.
* Cast.gd animates the three separate character illustrations with timed pose changes, pointer motion and shadows. The floating banknotes are the supplied images. Four transparent Gemini cutouts provide the cash poses. The two non-cash reaction poses are unchanged.
* Backend/Service/auth.py uses Werkzeug password hashing and parameterized MySQL queries. A successful login returns a temporary session token. The app checks the session every 30 seconds. Logout removes the token. Restarting the service ends sessions but keeps accounts.
* Backend/Service/local.py handles Windows database startup. Local data and generated database credentials live in Backend/.accounts. Keep that folder private. The ZIP excludes it.

This is a local classroom prototype. It uses a loopback development server with no email verification, password reset or internet deployment. Use test credentials only. The preview is silent.



