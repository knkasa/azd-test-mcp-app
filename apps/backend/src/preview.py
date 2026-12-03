"""Service-search-only deployment entry point; legacy routes remain in src.main."""

from .main import create_app

app = create_app(service_search_only=True)
