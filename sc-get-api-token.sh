#!/usr/bin/env bash

sourcedEnv=${SOURCED_ENV:-0}
if [ "$sourcedEnv" -ne 1 ]; then
    source .env
fi
base64ClientCredentials=$(printf "${CLIENT_ID}:${CLIENT_SECRET}" | base64 --wrap 0)

# If your client_id is "my_client_id" and client_secret is "my_client_secret"
# The concatenated string would be "my_client_id:my_client_secret"
# The Base64 encoded string of "my_client_id:my_client_secret" is "bXlfY2xpZW50X2lkOm15X2NsaWVudF9zZWNyZXQ="

authResponseJson="$(< authToken.json)"
# first, check for existing authToken.json
if [ -z "$authResponseJson" ]; then
    authResponseJson="$(
        curl -X POST "https://secure.soundcloud.com/oauth/token" \
            -H  "accept: application/json; charset=utf-8" \
            -H  "Content-Type: application/x-www-form-urlencoded" \
            -H  "Authorization: Basic ${base64ClientCredentials}" \
            --data-urlencode "grant_type=client_credentials" | \
        tee authToken.json
    )"
    # write the time of the fetch (file's last modification) to a new custom field in the json called fetch_time
    authResponseJson="$(jq --arg fetch_time $(date +%s -r authToken.json) '. + $ARGS.named' authToken.json)"
    echo "$authResponseJson" > authToken.json
else
    echo "Using cached authToken.json" | tee -a error.txt
fi

