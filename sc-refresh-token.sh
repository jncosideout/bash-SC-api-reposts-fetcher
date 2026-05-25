#!/usr/bin/env bash

sourcedEnv=${SOURCED_ENV:-0}
if [ "$sourcedEnv" -ne 1 ]; then
    source .env
fi

refreshApiToken() {
    authResponseJson=$(curl -X POST "https://secure.soundcloud.com/oauth/token" \
                            -H  "accept: application/json; charset=utf-8" \
                            -H  "Content-Type: application/x-www-form-urlencoded" \
                            --data-urlencode "grant_type=refresh_token" \
                            --data-urlencode "client_id=$CLIENT_ID" \
                            --data-urlencode "client_secret=$CLIENT_SECRET" \
                            --data-urlencode "refresh_token=$1" | \
                    tee authToken.json
    )
}