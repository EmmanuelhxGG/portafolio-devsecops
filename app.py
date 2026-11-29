"""Aplicación de laboratorio para el portafolio DevSecOps."""

from flask import Flask, render_template_string, request

from prometheus_client import Counter, make_wsgi_app
from werkzeug.middleware.dispatcher import DispatcherMiddleware

app = Flask(__name__)
app.wsgi_app = DispatcherMiddleware(
    app.wsgi_app, {"/metrics": make_wsgi_app()}
)

REQUESTS = Counter(
    "app_requests_total",
    "Peticiones HTTP atendidas por Flask",
    ["method", "endpoint", "status"],
)

@app.after_request
def count_requests(response):
    """Registra las peticiones sin guardar nombres ni datos del usuario."""
    REQUESTS.labels(
        request.method,
        request.endpoint or "unknown",
        str(response.status_code),
    ).inc()
    return response


@app.get("/")
def index():
    """Devuelve el estado básico de la aplicación."""
    return {"application": "portafolio-devsecops", "status": "ok"}


@app.get("/hello")
def hello():
    """Saluda al usuario validando su nombre y escapando la salida."""
    name = request.args.get("name", "Visitante").strip()

    if not name or len(name) > 100:
        return {"error": "El nombre debe tener entre 1 y 100 caracteres."}, 400

    return render_template_string("<h1>Hola, {{ name }}</h1>", name=name)


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000, debug=False)
