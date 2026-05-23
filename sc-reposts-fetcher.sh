#!/usr/bin/env bash

source .env
SOURCED_ENV=1
source sc-get-api-token.sh
BEARER_TOKEN=$(jq -r '.access_token' <<< "$authResponseJson")
REFRESH_TOKEN=$(jq -r '.refresh_token' <<< "$authResponseJson")
SONG_LIMIT=2
REPOSTS_ENDPOINT="https://api.soundcloud.com/users/soundcloud%3Ausers%3A${USER_ID}/reposts/tracks?access=playable,preview,blocked&limit=${SONG_LIMIT}&linked_partitioning=true"

requestSongs() {
    local songCollection
    while
        RESPONSE_JSON="$( curl -X 'GET' \
                        "$REPOSTS_ENDPOINT" \
                        -H 'accept: application/json; charset=utf-8' \
                        -H "Authorization: Bearer $BEARER_TOKEN"
                    )"
        # RESPONSE_JSON=$(< sample-reposts-resp.json) # uncomment for testing
        songCollection=$(jq -r '.collection' <<< "$RESPONSE_JSON")
        # Only error responses have the 'code' field
        HTTP_RESP_CODE=$(jq -r '.code' <<< "$RESPONSE_JSON")
        # check while-loop condition
        [ "$HTTP_RESP_CODE" = 'null' ] && \
            [ "$songCollection" != 'null' ] && \
            echo "$songCollection" | jq --exit-status '.collection | isempty(.[]) | not' >/dev/null
    do
        echo "got songs"
        jq -r '.[].permalink_url' <<< "$songCollection" | cut -d '?' -f 1 >> newSongList.txt
        REPOSTS_ENDPOINT=$(jq -r '.next_href' <<< "$RESPONSE_JSON")
    done
}

requestSongs
echo "Finished"