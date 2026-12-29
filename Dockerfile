FROM python:3.12-slim

# copy uv binaries
COPY --from=ghcr.io/astral-sh/uv:0.11.30 /uv /uvx /bin/

# set working directory
WORKDIR /app

# install dependencies
COPY pyproject.toml uv.lock .
RUN uv sync --frozen --no-dev
ENV PATH="/app/.venv/bin:$PATH"

# copy application files
COPY ./static ./static
COPY ./templates ./templates
COPY ./html_static ./html_static
COPY hello.py .python-version .

# run the application
EXPOSE 8000
CMD ["gunicorn", "hello:app", "--bind", "0.0.0.0:8000"]