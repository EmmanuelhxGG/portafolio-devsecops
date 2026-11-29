"""Pruebas funcionales y de seguridad de la aplicación."""

import unittest
from app import app


class AppTests(unittest.TestCase):
    def setUp(self):
        app.config["TESTING"] = True
        self.client = app.test_client()

    def test_estado(self):
        response = self.client.get("/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.get_json()["status"], "ok")

    def test_saludo(self):
        response = self.client.get("/hello", query_string={"name": "TEST"})
        self.assertEqual(response.status_code, 200)
        self.assertIn(b"Hola, TEST", response.data)

    def test_nombre_predeterminado(self):
        response = self.client.get("/hello")
        self.assertEqual(response.status_code, 200)
        self.assertIn(b"Visitante", response.data)

    def test_nombre_vacio_o_espacios(self):
        for name in ("", "   "):
            with self.subTest(name=name):
                response = self.client.get("/hello", query_string={"name": name})
                self.assertEqual(response.status_code, 400)

    def test_limite_longitud(self):
        for length, expected in ((100, 200), (101, 400)):
            with self.subTest(length=length):
                response = self.client.get(
                    "/hello", query_string={"name": "a" * length}
                )
                self.assertEqual(response.status_code, expected)

    def test_escape_html(self):
        payload = "<script>alert(1)</script>"
        response = self.client.get("/hello", query_string={"name": payload})
        self.assertEqual(response.status_code, 200)
        self.assertNotIn(payload.encode(), response.data)
        self.assertIn(b"&lt;script&gt;", response.data)


if __name__ == "__main__":
    unittest.main()
