# agrilink-capstone.
AgriLink
Group Members
•	Mwiwa Yusuf — 241-22302-7061
•	NALULE AISHA-241-22302-7181
•	NAKIRANDA HAFISWA-241-22302-7161
    EBBA ALI :241-22302-7221
Project Idea

AgriLink is a mobile marketplace connecting farmers in Uganda directly with buyers. Farmers list produce with photos and prices; buyers search and place orders; farmers accept or reject orders; admins manage products, users, and advisory articles.
Features
•	User registration and login (Farmer, Buyer, Admin)
•	JWT authentication with bcrypt password hashing
•	Farmer listing CRUD with image upload
•	Buyer search by crop name or location
•	Order placement, acceptance, rejection, and stock deduction
•	In-app messaging and phone calling
•	Admin dashboard: user suspension, product catalogue, advisory articles
Repository Structure
•	backend/ — FastAPI server, SQLite database, API logic
•	frontend/ — Flutter mobile application
•	docs/ — design document, ERD, API documentation, screenshots
Backend Setup
See backend/README.md.
Quick steps:
cd backend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
# create .env with SECRET_KEY=...
uvicorn main:app --host 0.0.0.0 --reload

Swagger docs: http://127.0.0.1:8000/docs
Admin Setup
python create_admin.py

Default admin:
•	Email: admin@example.com
•	Password: admin12345
Environment Variables
Copy .env.example to .env and set SECRET_KEY.

Team Contribution
•	Backend,(MWIWA YUSUF) database,(MWIWA YUSUF,NALULE AISHA) authentication, and integration: Mwiwa Yusuf
•	UI testing, documentation, and review: [NAKIRANDA HAFISWA,EBBA ALI,NALULE AISHA],frontend:Nalule Aisha


