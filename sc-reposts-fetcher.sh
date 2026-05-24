#!/usr/bin/env bash

source .env
SOURCED_ENV=1
source sc-get-api-token.sh
source sc-refresh-token.sh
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
        if [ "$songCollection" != 'null' ] && \
            [ echo "$songCollection" | jq --exit-status '.collection | isempty(.[])' >/dev/null ] && \
            [ echo "$songCollection" | jq --exit-status '.next_href | isempty(.)' >/dev/null ];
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
            echo "$songCollection" | jq --exit-status '.collection | isempty(.[]) | not' >/dev/null;
        then
            echo "got songs"
            jq -r '.[].permalink_url' <<< "$songCollection" | cut -d '?' -f 1 >> newSongList.txt
            REPOSTS_ENDPOINT=$(jq -r '.next_href' <<< "$RESPONSE_JSON")
        else
            echo "No songs collected. HTTP Response code from json payload: $HTTP_RESP_CODE"
            jq . <<< "$RESPONSE_JSON"
            exit
    done
}

while
    requestSongs
    # check while-loop condition
    [ "$HTTP_RESP_CODE" != 'null' ] && [ "$HTTP_RESP_CODE" != '200' ]
do
    refreshApiToken "$REFRESH_TOKEN"
    BEARER_TOKEN=$(jq -r '.access_token' <<< "$authResponseJson")
    REFRESH_TOKEN=$(jq -r '.refresh_token' <<< "$authResponseJson")
done
echo "Finished"
