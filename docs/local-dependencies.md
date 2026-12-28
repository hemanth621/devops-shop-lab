# Local Currency, Shipping and Quote

These three services share the default Compose network. No extra host ports are needed. From the repository root in Git Bash, keep the existing storefront running with the same Compose project name. Both frontend and checkout should have CURRENCY_ADDR=currency:7000 and SHIPPING_ADDR=shipping:50050. The extension can also run independently.

```bash
docker compose -f compose.dependencies.yaml config --quiet
COMPOSE_PARALLEL_LIMIT=1 docker compose -f compose.dependencies.yaml up -d --build --wait
docker compose -f compose.dependencies.yaml ps
```

Compose may flag the existing app as orphaned. Keep those containers. To manage both files together when your local docker-compose.yaml is present, use `docker compose -f docker-compose.yaml -f compose.dependencies.yaml up -d --no-build`. The extension does not supply the five original images.

With the storefront running, test through Next.js. Expect a currency list containing USD, a money object for shipping and a list of products.

```bash
curl -fsS http://localhost:8080/api/currency
curl -fsSG http://localhost:8080/api/shipping --data-urlencode 'itemList=[{"productId":"OLJCESPC7Z","quantity":1}]' --data-urlencode 'address={}' --data-urlencode currencyCode=USD
curl -fsS 'http://localhost:8080/api/products?currencyCode=USD'
```

Shipping requests a demo price from Quote over HTTP. Prices are randomized. Currency uses static demo rates. No collector is included so telemetry export warnings are possible. Email, ads, recommendations, image hosting and browser rendering are outside this extension.

## Source

Imported from [OpenTelemetry Demo 2.0.0](https://github.com/open-telemetry/opentelemetry-demo/tree/2.0.0/src) under [Apache 2.0](../third_party/opentelemetry-demo/LICENSE). Currency and Shipping Dockerfiles limit build parallelism to two jobs. Currency defaults to the upstream SDK version. The services use this repository's existing pb/demo.proto.
