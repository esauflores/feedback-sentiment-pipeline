# Feedback Sentiment Pipeline

Serverless feedback processing pipeline using Pub/Sub, Cloud Functions, Natural Language API, and Slack.

## Architecture

```
    HTTP Request
        │
        ▼
┌─────────────────────┐
│  feedback-ingest    │
└────────┬────────────┘
         │
         │ Pub/Sub
         │
         ▼
┌─────────────────────┐
│   feedback-topic    │
└────────┬────────────┘
         │
         ├──────────────┐
         │              │
         ▼              ▼
┌──────────────────┐ ┌──────────────────┐
│ sentiment-pos    │ │ sentiment-neg    │
│ (score ≥ 0.3)    │ │ (score ≤ -0.3)   │
│ Slack #followup  │ │ Slack #support   │
└──────────────────┘ └──────────────────┘
```

## Project Structure

```
08-pub-sub/
├── ingest/              # HTTP → Pub/Sub
│   ├── main.py
│   └── requirements.txt
├── sentiment-pos/       # Pub/Sub → Slack #followup
│   ├── main.py
│   └── requirements.txt
├── sentiment-neg/       # Pub/Sub → Slack #support
│   ├── main.py
│   └── requirements.txt
├── Justfile
└── README.md
```

## Prerequisites

- [just](https://github.com/casey/just#installation)
- Google Cloud SDK
- Slack app with `chat:write` scope, invited to `#followup` and `#support`
- Slack Bot Token stored in Secret Manager as `slack-token`

## Setup

```sh
just setup
```

This creates:
- Service account `feedback-sa` with minimal permissions
- Pub/Sub topic `feedback-topic` with `positive-sub` and `negative-sub` subscriptions
- Grants SA access to Secret Manager, Pub/Sub, and Logging

## Slack Setup

1. Go to https://api.slack.com/apps → **Create New App** → **From scratch**
2. **OAuth & Permissions** → **Bot Token Scopes** → add `chat:write`
3. **Install to Workspace** → copy token
4. Store token: `echo -n "xoxb-..." | gcloud secrets create slack-token --data-file=-`
5. Invite bot: `/invite @Feedback Bot` in `#followup` and `#support`

## Deploy

```sh
just deploy
```

## Usage

| Command | Description |
|---------|-------------|
| `just setup` | Create SA, topic, subscriptions, permissions |
| `just deploy` | Deploy all 3 functions |
| `just trigger "text"` | Send a test message |
| `just undeploy` | Delete all 3 functions |

### Testing

```sh
# Positive (goes to #followup)
just trigger "Great product, really love it!"

# Negative (goes to #support)
just trigger "This is terrible, I want a refund"

# Neutral (no Slack alert)
just trigger "The product is okay I guess"
```

## API

- **Sentiment Analysis**: Google Cloud Natural Language API
- **Messaging**: Slack `chat.postMessage` via Bot Token
