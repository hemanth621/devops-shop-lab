# Cart service

The cart stores each user's items in Redis using StackExchange.Redis. Adding an item or clearing a cart resets its 60-minute expiry. Set REDIS_ADDR to the Redis host and port. Compose supplies redis:6379 on its internal network.

## Local lab

Run these commands from the repository root with Docker Compose. This starts only the cart and Redis. The storefront is separate.

```sh
docker compose -f compose.cart.yaml up -d --build
docker compose -f compose.cart.yaml ps
docker compose -f compose.cart.yaml exec redis redis-cli ping
```

Expect PONG from Redis. The cart listens for gRPC on localhost:7070. Redis has no published host port. The original feature flags and telemetry integrations are outside this lab and may log connection errors.

Stop the lab with `docker compose -f compose.cart.yaml down`. The redis-data volume survives restarts.

## .NET tests

From the repository root, run `dotnet test src/cart/cart.sln` with the .NET 8 SDK.
