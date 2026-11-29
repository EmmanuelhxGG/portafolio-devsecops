"""Aplicación de laboratorio para el portafolio DevSecOps."""

from flask import Flask, render_template_string, request

app = Flask(__name__)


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
