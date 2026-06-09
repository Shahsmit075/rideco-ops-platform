FROM python:3.11-slim

WORKDIR /app

# Install Azure SDK
RUN pip install azure-storage-blob

# Copy upload script
COPY upload_to_adls.py .

# CSV files will be mounted as a volume at /data/
# The script reads from /data/filename.csv

CMD ["python", "upload_to_adls.py"]
