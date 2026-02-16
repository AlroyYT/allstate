import json
import gzip
import boto3
from io import BytesIO

s3 = boto3.client("s3")

PII_FIELDS = {"latitude", "longitude", "geoPointArray"}

def lambda_handler(event, context):
    record = event["Records"][0]
    bucket = record["s3"]["bucket"]["name"]
    key = record["s3"]["object"]["key"]

    # Read raw gzipped file
    obj = s3.get_object(Bucket=bucket, Key=key)
    raw_data = gzip.decompress(obj["Body"].read()).decode("utf-8")

    cleaned_lines = []

    for line in raw_data.splitlines():
        data = json.loads(line)

        trips = data.get("response", {}).get("records", {}).get("records", [])
        for trip in trips:
            for field in PII_FIELDS:
                trip.pop(field, None)

        cleaned_lines.append(json.dumps(data))

    # Write cleaned version
    clean_key = key.replace("raw/", "clean/")

    gz = BytesIO()
    with gzip.GzipFile(fileobj=gz, mode="wb") as f:
        f.write("\n".join(cleaned_lines).encode())

    s3.put_object(
        Bucket=bucket,
        Key=clean_key,
        Body=gz.getvalue(),
        ContentType="application/json",
        ContentEncoding="gzip"
    )

    return {"status": "success"}
