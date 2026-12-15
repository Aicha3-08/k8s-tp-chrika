# api/test_app.py : test exécuté par la CI avant le build de l'image
from app import app


def test_health():
    client = app.test_client()
    reponse = client.get("/api/health")
    assert reponse.status_code == 200
    assert reponse.get_data(as_text=True).startswith("ok")
