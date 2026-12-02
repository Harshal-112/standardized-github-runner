from src.app import get_service_status


def test_service_status():
    result = get_service_status()

    assert result["service"] == "runner-python-service"
    assert result["status"] == "healthy"
