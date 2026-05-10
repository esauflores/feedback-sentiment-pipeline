import os
import json
import base64
import requests
from google.cloud import language_v1, secretmanager

PROJECT_ID = os.environ.get("PROJECT_ID")
SLACK_CHANNEL = "#support"


def get_slack_token():
    client = secretmanager.SecretManagerServiceClient()
    name = f"projects/{PROJECT_ID}/secrets/slack-token/versions/latest"
    response = client.access_secret_version(request={"name": name})
    return response.payload.data.decode("utf-8")


def analyze_sentiment(text):
    client = language_v1.LanguageServiceClient()
    doc = language_v1.Document(content=text, type_=language_v1.Document.Type.PLAIN_TEXT)
    sentiment = client.analyze_sentiment(document=doc).document_sentiment
    return sentiment.score, sentiment.magnitude


def send_slack(text):
    token = get_slack_token()
    requests.post(
        "https://slack.com/api/chat.postMessage",
        headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
        json={"channel": SLACK_CHANNEL, "text": text},
    )


def process(event, context):
    try:
        data = json.loads(base64.b64decode(event["data"]).decode("utf-8"))
        score, _ = analyze_sentiment(data["message"])

        if score <= -0.3:
            msg = f"👎 Negative feedback from {data['user_id']}: {data['message']}"
            send_slack(msg)
            print(f"Sent to {SLACK_CHANNEL}: {msg}")
        else:
            print(f"Skipped (score {score:.2f} > -0.3)")

    except Exception as e:
        print(f"Error: {e}")
        raise
