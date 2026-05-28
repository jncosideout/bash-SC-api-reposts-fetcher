#!/usr/bin/env bash

sourcedEnv=${SOURCED_ENV:-0}
if [ "$sourcedEnv" -ne 1 ]; then
    source .env
fi
base64ClientCredentials=$(printf "${CLIENT_ID}:${CLIENT_SECRET}" | base64 --wrap 0)

# If your client_id is "my_client_id" and client_secret is "my_client_secret"
# The concatenated string would be "my_client_id:my_client_secret"
# The Base64 encoded string of "my_client_id:my_client_secret" is "bXlfY2xpZW50X2lkOm15X2NsaWVudF9zZWNyZXQ="

authResponseJson="$(
    curl -X POST "https://secure.soundcloud.com/oauth/token" \
        -H  "accept: application/json; charset=utf-8" \
        -H  "Content-Type: application/x-www-form-urlencoded" \
        -H  "Authorization: Basic ${base64ClientCredentials}" \
        --data-urlencode "grant_type=client_credentials" | \
    tee authToken.json
)"

# authResponseJson="$(< authToken.json)" # uncomment for testing
