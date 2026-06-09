import os
from azure.storage.blob import BlobServiceClient

def upload_files():
    connection_string = os.environ["ADLS_CONNECTION_STRING"]
    container_name    = os.environ["ADLS_CONTAINER"]
    log_level         = os.environ.get("LOG_LEVEL", "INFO")

    data_dir = "/data"

    print(f"[{log_level}] Uploading all files from {data_dir}")

    blob_service = BlobServiceClient.from_connection_string(connection_string)
    container    = blob_service.get_container_client(container_name)

    for file_name in os.listdir(data_dir):
        if file_name.endswith(".csv"):
            local_file_path = os.path.join(data_dir, file_name)
            blob_path = f"raw/{file_name}"

            print(f"[{log_level}] Uploading {file_name}...")

            with open(local_file_path, "rb") as f:
                container.upload_blob(
                    name=blob_path,
                    data=f,
                    overwrite=True
                )

    print(f"[{log_level}] All files uploaded successfully!")

if __name__ == "__main__":
    upload_files()
