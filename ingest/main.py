import os
import json
from google.cloud import pubsub_v1

PROJECT_ID = os.environ.get("PROJECT_ID")
TOPIC = "feedback-topic"


def ingest(request):
    try:
        body = request.get_json()
        if not body or "user_id" not in body or "message" not in body:
            return (json.dumps({"error": "user_id and message required"}), 400)

        publisher = pubsub_v1.PublisherClient()
        topic_path = publisher.topic_path(PROJECT_ID, TOPIC)
        data = json.dumps(body).encode("utf-8")
        publisher.publish(topic_path, data)

        return (json.dumps({"status": "published", "user_id": body["user_id"]}), 200)

    except Exception as e:
        return (json.dumps({"error": str(e)}), 500)
