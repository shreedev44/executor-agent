# ---------- Build stage ----------
FROM debian:bookworm-slim AS builder

RUN apt-get update && apt-get install -y \
    curl \
    build-essential \
    pkg-config \
    libssl-dev \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN curl https://sh.rustup.rs -sSf | sh -s -- -y
ENV PATH="/root/.cargo/bin:$PATH"

WORKDIR /build
COPY . .
RUN cargo build --release

# ---------- Runtime stage ----------
FROM debian:bookworm-slim

# Minimal runtime deps
RUN apt-get update && apt-get install -y \
    nodejs \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# ---- Create non-root user ----
RUN useradd -m -u 10001 executor

# ---- Fix /tmp permissions (CRITICAL) ----
RUN chmod 1777 /tmp

WORKDIR /app

# ---- Copy binary and lock permissions ----
COPY --from=builder /build/target/release/container_agent /app/executor
RUN chown executor:executor /app/executor \
    && chmod 0555 /app/executor

# ---- Drop privileges ----
USER executor

EXPOSE 8000

ENTRYPOINT ["/app/executor"]
