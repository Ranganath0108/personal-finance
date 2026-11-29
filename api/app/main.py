from fastapi import FastAPI

app = FastAPI(title="Personal Finance API")


@app.get("/health")
def health():
    return {"status": "ok"}
