import os

import secrets
import time
import mysql.connector
from flask import Flask, request
from werkzeug.security import generate_password_hash, check_password_hash

app = Flask(__name__)
app.config["MAX_CONTENT_LENGTH"] = 4096
sessions = {}

attempts = []
def connect():
    return mysql.connector.connect(user="village", password=os.environ["GAME_DB_PASSWORD"],
                                   host="127.0.0.1", port=33470, database="corruption")

def authenticate(data, db, cursor):
    now = time.time()
    while attempts and now - attempts[0] > 60:
        attempts.pop(0)
    if len(attempts) >= 30:
        return {"message":"Please wait a minute."}
    attempts.append(now)
    name = data.get("name","").strip()
    password = data.get("password","")
    if not name.isalnum() or not 3 <= len(name) <= 16:
        return {"message":"Use 3 to 16 letters or numbers."}
    if data["action"] == "register":
        email = data.get("email","").strip()
        if email.count("@") != 1 or email.startswith("@") or email.endswith("@") or " " in email or len(email) > 150 or len(password) < 10:
            return {"message":"Check email and use 10+ password characters."}
        try:
            cursor.execute("INSERT INTO account(username,email,password_hash) VALUES(%s,%s,%s)",
                           (name,email,generate_password_hash(password)))
            cursor.execute("INSERT INTO player VALUES(%s,%s)",(cursor.lastrowid,name))
            db.commit()
        except mysql.connector.IntegrityError:
            return {"message":"Name or email already registered."}
    cursor.execute("SELECT user_id,username,password_hash FROM account WHERE username=%s",(name,))
    row = cursor.fetchone()
    if not row or not row[2] or not check_password_hash(row[2],password):
        return {"message":"Check your username and password."}
    cursor.execute("SELECT admin_level FROM admin WHERE user_id=%s",(row[0],))
    token = secrets.token_urlsafe(32)
    sessions[token] = {"id":row[0],"name":row[1],"admin":bool(cursor.fetchone()),"expires":now+7200}
    return {"token":token,"name":row[1],"admin":sessions[token]["admin"]}


@app.post("/auth")
def account():
    data = request.get_json()
    if not isinstance(data,dict):
        return {"message":"Invalid form."}
    for value in data.values():
        if not isinstance(value,str):
            return {"message":"Invalid form."}
    action = data.get("action")
    if action in ["login","register"]:
        with connect() as db:
            return authenticate(data,db,db.cursor())
    token = data.get("token","")
    user = sessions.get(token)
    if not user or time.time() >= user["expires"]:
        sessions.pop(token,None)
        return {"message":"Sign in again."}
    if action == "logout":
        sessions.pop(token)
        return {"ok":True}
    return {"name":user["name"],"admin":user["admin"]}

from game_api import register_game_routes
register_game_routes(app, sessions, connect)
