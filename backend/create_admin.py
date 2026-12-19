import sqlite3
import bcrypt

conn = sqlite3.connect('agrilink.db')
cursor = conn.cursor()

cursor.execute("DELETE FROM users WHERE email = 'admin@example.com'")

password = 'admin12345
'
hashed = bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')

cursor.execute('''
    INSERT INTO users (full_name, phone, email, password_hash, role, is_active) 
    VALUES (?, ?, ?, ?, ?, ?)
''', ('Admin', '0757276991', 'admin@example.com', hashed, 'admin', 1))

conn.commit()
conn.close()

print("SUCCESS! Admin created.")
print("Email: admin@example.com")
print("Password: admin12345")
