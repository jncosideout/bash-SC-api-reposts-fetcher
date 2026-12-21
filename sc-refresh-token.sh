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
    # write the time of the fetch (file's last modification) to a new custom field in the json called fetch_time
    authResponseJson="$(jq --arg fetch_time $(date +%s -r authToken.json) '. + $ARGS.named' authToken.json)"
    echo "$authResponseJson" > authToken.json
}