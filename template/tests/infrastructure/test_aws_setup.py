import os
from pathlib import Path

import boto3
import pytest
from dotenv import load_dotenv

# These tests make REAL calls to AWS: they require valid AWS credentials
# (SSO, IAM role, or env keys) and an existing S3 bucket. They are excluded from
# the default run (see the markers in pyproject.toml) and started with
# `make test_integration`.
pytestmark = pytest.mark.integration

PROJECT_ROOT = Path(__file__).resolve().parent.parent.parent

load_dotenv(PROJECT_ROOT / ".env")


def test_aws_caller_identity():
    """Verify we can authenticate against AWS STS."""
    region = os.getenv("AWS_REGION", "eu-west-1")
    try:
        identity = boto3.client("sts", region_name=region).get_caller_identity()
        assert identity.get("Account"), "❌ AWS authentication failed: missing account ID."
    except Exception as error:
        pytest.fail(f"❌ Could not authenticate to AWS: {error}")


def test_setup_s3_bucket():
    """Verify that the configured S3 bucket exists and is accessible."""
    bucket = os.getenv("S3_BUCKET")
    assert bucket, "❌ S3_BUCKET is not defined in your environment."

    region = os.getenv("AWS_REGION", "eu-west-1")
    try:
        boto3.client("s3", region_name=region).head_bucket(Bucket=bucket)
    except Exception as error:
        pytest.fail(f"❌ S3 bucket '{bucket}' not found or not accessible: {error}")
