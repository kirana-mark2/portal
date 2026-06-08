import os
from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
from .models import init_db
from .routers import auth, articles, users

STATIC_DIR = "/app/app/static"

app = FastAPI(
    title="Portal Dedy ODS",
    description="Aplikasi portal pribadi – Bahasa Indonesia",
    version="0.1.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Mount static files (CSS, JS, images)
app.mount("/static", StaticFiles(directory=STATIC_DIR), name="static")


@app.on_event("startup")
def startup():
    init_db()


# Include API routers
app.include_router(auth.router, prefix="/api/auth")
app.include_router(articles.router, prefix="/api/articles")
app.include_router(users.router, prefix="/api/users")


# Serve HTML pages
@app.get("/", response_class=HTMLResponse)
def serve_index():
    with open(os.path.join(STATIC_DIR, "index.html"), "r", encoding="utf-8") as f:
        return HTMLResponse(content=f.read())


@app.get("/login", response_class=HTMLResponse)
def serve_login():
    with open(os.path.join(STATIC_DIR, "login.html"), "r", encoding="utf-8") as f:
        return HTMLResponse(content=f.read())


@app.get("/dashboard", response_class=HTMLResponse)
def serve_dashboard():
    with open(os.path.join(STATIC_DIR, "dashboard.html"), "r", encoding="utf-8") as f:
        return HTMLResponse(content=f.read())


@app.get("/about", response_class=HTMLResponse)
def serve_about():
    with open(os.path.join(STATIC_DIR, "about.html"), "r", encoding="utf-8") as f:
        return HTMLResponse(content=f.read())


@app.get("/contact", response_class=HTMLResponse)
def serve_contact():
    with open(os.path.join(STATIC_DIR, "contact.html"), "r", encoding="utf-8") as f:
        return HTMLResponse(content=f.read())


@app.get("/portfolio", response_class=HTMLResponse)
def serve_portfolio():
    with open(os.path.join(STATIC_DIR, "portfolio.html"), "r", encoding="utf-8") as f:
        return HTMLResponse(content=f.read())


@app.get("/articles", response_class=HTMLResponse)
def serve_articles():
    with open(os.path.join(STATIC_DIR, "articles.html"), "r", encoding="utf-8") as f:
        return HTMLResponse(content=f.read())
