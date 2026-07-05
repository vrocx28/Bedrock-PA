"""
Minimal fixed-window rate limiter backed by DynamoDB.
Not perfectly precise (fixed window vs sliding window) but sufficient
to stop a scraper from burning through Bedrock token budget while
staying entirely inside DynamoDB's always-free tier.
"""
import os
import time
import boto3
from botocore.exceptions import ClientError

TABLE_NAME = os.environ.get("RATE_LIMIT_TABLE", "")
WINDOW_SECONDS = 60
MAX_REQUESTS_PER_WINDOW = 5

_dynamodb = boto3.resource("dynamodb")


def is_rate_limited(client_key: str) -> bool:
    """Returns True if this client should be blocked."""
    if not TABLE_NAME:
        return False  # fail open only if misconfigured locally

    table = _dynamodb.Table(TABLE_NAME)
    now = int(time.time())
    window_start = now - (now % WINDOW_SECONDS)
    item_key = f"{client_key}:{window_start}"
    expires_at = window_start + WINDOW_SECONDS + 60  # TTL cleanup buffer

    try:
        resp = table.update_item(
            Key={"client_key": item_key},
            UpdateExpression="SET request_count = if_not_exists(request_count, :zero) + :incr, expires_at = :ttl",
            ExpressionAttributeValues={":zero": 0, ":incr": 1, ":ttl": expires_at},
            ReturnValues="UPDATED_NEW",
        )
        count = resp["Attributes"]["request_count"]
        return count > MAX_REQUESTS_PER_WINDOW
    except ClientError:
        # Don't let a DynamoDB hiccup take the whole demo down
        return False
