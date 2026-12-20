from fastapi.testclient import TestClient

from app.main import app


def test_play_assets_and_auth_boundary():
    client = TestClient(app)
    page = client.get('/play/')
    assert page.status_code == 200
    assert '夜话' in page.text
    assert client.get('/play/play.css').status_code == 200
    js = client.get('/play/play.js')
    assert js.status_code == 200
    assert 'localStorage' not in js.text
    assert 'sessionStorage' not in js.text
    assert 'innerHTML' not in js.text
    assert client.get('/api/characters').status_code == 401
    assert client.get('/').json()['service'] == 'AI Roleplay Chat'


def test_invite_only(monkeypatch):
    from app.api import auth
    monkeypatch.setattr(auth, 'REGISTRATION_OPEN', False)
    response = TestClient(app).post('/api/auth/register',
                                    json={'username': 'guest', 'password': 'example-123'})
    assert response.status_code == 403


def test_daily_limit(monkeypatch, tmp_path):
    import pytest
    from app.llm import adapter
    monkeypatch.setattr(adapter, 'DATA_DIR', tmp_path)
    monkeypatch.setattr(adapter, 'LLM_DAILY_LIMIT', 1)
    adapter.reserve_call()
    with pytest.raises(RuntimeError, match='上限'):
        adapter.reserve_call()
