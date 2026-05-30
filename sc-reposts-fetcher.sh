#!/usr/bin/env bash

source .env
SOURCED_ENV=1
source sc-get-api-token.sh
source sc-refresh-token.sh
resetApiToken() {
    BEARER_TOKEN=$(jq -r '.access_token' <<< "$authResponseJson")
    REFRESH_TOKEN=$(jq -r '.refresh_token' <<< "$authResponseJson")
    TOKEN_EXPIRATION=$(jq -r '.expires_in' <<< "$authResponseJson")
    TOKEN_EXPIRATION=$(($(date +%s) + $TOKEN_EXPIRATION))
}
resetApiToken
SONG_LIMIT=20
PAUSE=$(( 1 + SONG_LIMIT / 50 ))
REPOSTS_ENDPOINT="https://api.soundcloud.com/users/soundcloud%3Ausers%3A${USER_ID}/reposts/tracks?access=playable,preview,blocked&limit=${SONG_LIMIT}&linked_partitioning=true"

tokenHasExpired() { [ $(date +%s) -gt "$TOKEN_EXPIRATION" ]; }

requestSongs() {
    local songCollection
    while
        if tokenHasExpired; then break; fi
        echo "requesting songs"
        RESPONSE_JSON="$( curl -X 'GET' \
                        "$REPOSTS_ENDPOINT" \
                        -H 'accept: application/json; charset=utf-8' \
                        -H "Authorization: Bearer $BEARER_TOKEN"
                    )"
        # RESPONSE_JSON=$(< sample-reposts-resp.json) # uncomment for testing
        sleep $PAUSE
        songCollection=$(jq -r '.collection' <<< "$RESPONSE_JSON")
        if [ "$songCollection" != 'null' ] && \
            echo "$songCollection" | jq --exit-status 'isempty(.[])' >/dev/null
        then
            echo "No more songs to collect"
            exit
        fi
        
        # Only error responses have the http 'code' field
        HTTP_RESP_CODE=$(jq -r '.code' <<< "$RESPONSE_JSON")
        # check while-loop condition
        [ "$HTTP_RESP_CODE" = 'null' ]
    do
        if [ "$songCollection" != 'null' ] && \
            echo "$songCollection" | jq --exit-status 'isempty(.[]) | not' >/dev/null;
        then
            echo "got songs"
            jq -r '.[].permalink_url' <<< "$songCollection" | cut -d '?' -f 1 >> newSongList.txt
            REPOSTS_ENDPOINT=$(jq -r '.next_href' <<< "$RESPONSE_JSON")
        else
            echo "No songs collected"
            echo "=======json response dump========"
            jq . <<< "$RESPONSE_JSON"
            exit
        fi
        if [ "$REPOSTS_ENDPOINT" = 'null' ] || \
            echo "$RESPONSE_JSON" | jq --exit-status '.next_href == ""' >/dev/null;
        then
            echo "No more songs to collect"
            echo "=======json response dump========"
            jq . <<< "$RESPONSE_JSON"
            exit
        fi
    done
}

while
    requestSongs
    # check while-loop condition
    [ "$HTTP_RESP_CODE" != 'null' ] || tokenHasExpired
do
    refreshApiToken "$REFRESH_TOKEN"
    resetApiToken
done
echo "Finished"
