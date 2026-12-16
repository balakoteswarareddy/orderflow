import os
from functools import lru_cache

import certifi
import psycopg
from psycopg.rows import dict_row, DictRow
from azure.identity import AzureCliCredential, ManagedIdentityCredential

TOKEN_SCOPE = "https://ossrdbms-aad.database.windows.net/.default"


@lru_cache(maxsize=1)
def get_credential(mode):
    if mode == "azure-cli":
        return AzureCliCredential(
            tenant_id=os.getenv("AZURE_TENANT_ID") or None
        )

    if mode == "managed-identity":
        client_id = os.getenv("AZURE_CLIENT_ID")

        if client_id:
            return ManagedIdentityCredential(
                client_id=client_id
            )

        return ManagedIdentityCredential()

    raise ValueError("Unsupported authentication mode")


def connect() -> psycopg.Connection[DictRow]:
    mode = os.getenv("DB_AUTH_MODE", "password")

    if mode == "password":
        password = os.environ["DB_PASSWORD"]
    else:
        credential = get_credential(mode)
        password = credential.get_token(TOKEN_SCOPE).token

    return psycopg.connect(
        host=os.environ["DB_HOST"],
        port=int(os.getenv("DB_PORT", "5432")),
        dbname=os.environ["DB_NAME"],
        user=os.environ["DB_USER"],
        password=password,
        sslmode=os.getenv("DB_SSLMODE", "verify-full"),
        sslrootcert=os.getenv("DB_SSLROOTCERT") or certifi.where(),
        connect_timeout=5,
        row_factory=dict_row
    )
