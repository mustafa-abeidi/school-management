FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
EXPOSE 80
CMD ["sh", "-c", "python -c 'from app import init_db; init_db()' && flask --app app run --host=0.0.0.0 --port=80"]
