# Use a Python image with uv pre-installed
FROM ghcr.io/astral-sh/uv:python3.13-bookworm-slim

# Setup a non-root user
RUN groupadd --system --gid 999 nonroot \
  && useradd --system --gid 999 --uid 999 --create-home nonroot

# Install the project into `/app`
WORKDIR /app

# Enable bytecode compilation
ENV UV_COMPILE_BYTECODE=1

# Copy from the cache instead of linking
ENV UV_LINK_MODE=copy

# Omit development dependencies
ENV UV_NO_DEV=1

# Ensure installed tools can be executed out of the box
ENV UV_TOOL_BIN_DIR=/usr/local/bin

# Install git to allow installing fluxer-py from the git repository
RUN apt-get update && apt-get install -y git

# Install the project's dependencies using the lockfile and settings
COPY pyproject.toml uv.lock ./
RUN uv sync --locked --no-install-project

# Then, add the rest of the project source code and install it
# Installing separately from its dependencies allows optimal layer caching
COPY . /app
RUN uv sync --locked

# Place executables in the environment at the front of the path
ENV PATH="/app/.venv/bin:$PATH"

# Reset the entrypoint, don't invoke `uv`
ENTRYPOINT []

# Give the non-root user a writable directory for the database
RUN mkdir -p /app/data && chown nonroot:nonroot /app/data
ENV DB_PATH=/app/data/db.json

# Use the non-root user to run our application
USER nonroot

# Run the bot with uv
CMD ["uv", "run", "main.py"]
