project := "project-bf17aaec-fbc3-4e62-a95"
location := "asia-southeast1"
sa := "feedback-sa@" + project + ".iam.gserviceaccount.com"
message := "Great product, really love it!"

setup:
	gcloud iam service-accounts create feedback-sa --display-name="Feedback SA" || true
	gcloud projects add-iam-policy-binding {{project}} --member="serviceAccount:{{sa}}" --role=roles/pubsub.publisher
	gcloud projects add-iam-policy-binding {{project}} --member="serviceAccount:{{sa}}" --role=roles/pubsub.subscriber
	gcloud projects add-iam-policy-binding {{project}} --member="serviceAccount:{{sa}}" --role=roles/logging.logWriter
	gcloud secrets add-iam-policy-binding slack-token --member="serviceAccount:{{sa}}" --role=roles/secretmanager.secretAccessor
	gcloud iam service-accounts add-iam-policy-binding {{sa}} --member="serviceAccount:{{sa}}" --role=roles/iam.serviceAccountTokenCreator

deploy-ingest:
	gcloud functions deploy feedback-ingest \
	  --gen2 --runtime=python311 --region={{location}} \
	  --source=ingest --entry-point=ingest --trigger-http \
	  --no-allow-unauthenticated \
	  --service-account={{sa}} \
	  --set-env-vars=PROJECT_ID={{project}}

deploy-pos:
	gcloud functions deploy feedback-sentiment-pos \
	  --gen2 --runtime=python311 --region={{location}} \
	  --source=sentiment-pos --entry-point=process \
	  --trigger-topic=feedback-topic \
	  --service-account={{sa}} \
	  --set-env-vars=PROJECT_ID={{project}}

deploy-neg:
	gcloud functions deploy feedback-sentiment-neg \
	  --gen2 --runtime=python311 --region={{location}} \
	  --source=sentiment-neg --entry-point=process \
	  --trigger-topic=feedback-topic \
	  --service-account={{sa}} \
	  --set-env-vars=PROJECT_ID={{project}}

deploy: deploy-ingest deploy-pos deploy-neg

trigger message:
	gcloud functions call feedback-ingest --region={{location}} --gen2 --data='{"user_id": "test@example.com", "message": "{{message}}"}'
undeploy:
	gcloud functions delete feedback-ingest --region={{location}} --gen2 --quiet || true
	gcloud functions delete feedback-sentiment-pos --region={{location}} --gen2 --quiet || true
	gcloud functions delete feedback-sentiment-neg --region={{location}} --gen2 --quiet || true

all: setup deploy
