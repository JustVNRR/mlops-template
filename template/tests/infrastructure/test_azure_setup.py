import os
from pathlib import Path

import pytest
from azure.identity import DefaultAzureCredential
from azure.storage.blob import BlobServiceClient
from dotenv import load_dotenv

# These tests make REAL calls to Azure Storage: they require Azure credentials
# (`az login` / Managed Identity / AZURE_STORAGE_CONNECTION_STRING) and an
# existing Blob container. They are excluded from the default run and started
# with `make test_integration`.
pytestmark = pytest.mark.integration

PROJECT_ROOT = Path(__file__).resolve().parent.parent.parent

load_dotenv(PROJECT_ROOT / ".env")


def test_setup_azure_container():
    """Verify that the configured Azure Blob Storage container is accessible."""
    container = os.getenv("AZURE_STORAGE_CONTAINER")
    assert container, "❌ AZURE_STORAGE_CONTAINER is not defined in your environment."

    conn_str = os.getenv("AZURE_STORAGE_CONNECTION_STRING")
    account = os.getenv("AZURE_STORAGE_ACCOUNT")
    assert conn_str or account, "❌ Set AZURE_STORAGE_ACCOUNT or AZURE_STORAGE_CONNECTION_STRING in your .env."

    client = (
        BlobServiceClient.from_connection_string(conn_str)
        if conn_str
        else BlobServiceClient(
            account_url=f"https://{account}.blob.core.windows.net",
            credential=DefaultAzureCredential(),
        )
    )
    try:
        client.get_container_client(container).get_container_properties()
    except Exception as error:
        pytest.fail(f"❌ Azure container '{container}' not found or not accessible: {error}")
