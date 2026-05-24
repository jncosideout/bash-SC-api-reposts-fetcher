#!/usr/bin/env bash

USER_SEARCH_QUERY="stelloydtunes" #"$1"
# use jq to urlencode query
USER_SEARCH_QUERY=$(jq -r --null-input --arg q "$USER_SEARCH_QUERY" '$q|@uri')
BEARER_TOKEN="$2"

if [ -z "$BEARER_TOKEN" ]; then
    source sc-get-api-token.sh
    BEARER_TOKEN=$(jq -r '.access_token' <<< "$authResponseJson")
fi
userJson=$( curl -X 'GET' \
                "https://api.soundcloud.com/users?q=${USER_SEARCH_QUERY}&limit=2&offset=0&linked_partitioning=true" \
                -H 'accept: application/json; charset=utf-8' \
                -H "Authorization: Bearer $BEARER_TOKEN" | \
            tee user-query.json
)

# output user id
jq -r '.collection[]|.username,.urn' <<< "$userJson"



