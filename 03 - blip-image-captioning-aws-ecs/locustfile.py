from locust import HttpUser, task, between

class CaptioningUser(HttpUser):
    wait_time = between(1, 3)

    @task
    def generate_caption(self):
        with open("sample.jpg", "rb") as image_file:
            files = {"image": image_file}
            self.client.post("/caption", files=files)