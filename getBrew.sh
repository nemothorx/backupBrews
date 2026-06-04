#!/bin/bash

# a new implementation by Nemo, who wants to do things different enough that he's starting over. Also means this is a minimum viable implementation for now

# usage:
# $1 - shareID
# $2 - baseURL  (optional)
#   defaults to https://homebrewery.naturalcrit.com
#   likely alt to be given is http://localhost:8000
# $3 - name (to be used as filename) (optional)
#   defaults to the title found in the brew metadata
#
# Note on baseURL: $2 param can be given as "" on the commandline
# Thus using default baseURL but still allows specification of $3 as name
#
# Note on IDs: Each brew has *TWO* IDs:
#     - edit ID - used in the $baseURL/edit/$editID path
#     - share ID - used in the /download/, share/ and /source/ paths
#       - /download/ = properties, css and doc blocks, each encapsulated in ```.
#           This is what the "New > from file" expects, and the primary focus of this script
#       - /share/ = a nice webpage with an internal json version of document, and also document stats (edit version, creation and last modified datetimes, and so on)
#           I grab this for a few extra bits of info
#       - /source/ = older version of what "download" provides. It's html encapsulatyed (<code><pre>) and html encodes "<>&".
#           There isn't a reason to use this, so I dont.


# note on "publications_map.csv"
#   This is a CSV I use with three fields
#       1. full edit URL ($baseURL/edit/$editID)
#       2. shareID
#       3. Name (likely related to the title, but not required)
#   I mention this as a potential config file for this script, where
#       field 2 maps to $1
#       field 1 can be parsed to provide baseURL (ie, $2)
#       field 3 provides the name for $3
#   This would be more or less the equivalent to the -b option in the backupBrews script
#   TODO: look into implementing this!


[ -z "$1" ] && echo "\$1 as shareID.
\$2 (optional) as baseURL (default: https://homebrewery.naturalcrit.com)
\$3 (optional) as filename (default: brew title obtained from it's metadata)
" && exit 1

shareID=$1
baseurl=${2:-https://homebrewery.naturalcrit.com}
name=${3}
dt=$(date +%FT%T)

# download content and meta, save to a unique name

    # download | cleanup > save         # TODO: what "cleanup"?
curl -s "$baseurl/download/$shareID" > ${shareID}.${dt}
# this was 3.21.x and earlier
# curl -s "$baseurl/share/$shareID" | grep script.start_app | sed -e 's/.*script.start_app(//g ; s/)..script.*//g' | jq '. | del(.brew ["textBin", "text", "style"] )' > ${shareID}.${dt}.meta
# this is now for 3.22.0 and onwards:
curl -s "$baseurl/share/$shareID" | grep window.__INITIAL_PROPS__ | sed -e 's/.*window.__INITIAL_PROPS__ = //g ; s/<.script>//g' | jq '. | del(.brew ["textBin", "text", "style"] )' > ${shareID}.${dt}.meta
    # note that while the intention logic here is "get the 'download' version,
    # then get a few extra bits of metadata from the 'share' version,
    # from an information perspective the "share" version is a superset of
    # the "download version.
    # I could replace the 'download' and construct it from the 'share' via:
    # * metadata: jq '.brew | [.title,.description,.tags,.systems,.renderer,.theme,.snippets]' (barely the start of the solution for this. More fields maybe + yaml output
    # * style: jq -r '.brew.style'
    # * text: jq -r '.brew.text'
    # ...basically I don't do this because not worth it!

zcount=0
[ ! -s ${shareID}.${dt} ] && zcount=$((zcount+1))
[ ! -s ${shareID}.${dt}.meta ] && zcount=$((zcount+1))

if [ $zcount -gt 0 ]  ; then
    echo "!! Got $zcount zero-sized files"
    ls -l "${shareID}.${dt}" "${shareID}.${dt}.meta"
    echo "...I see no reason to continue"
fi

# Note that the ID can begin with a "-" which is a real pain when it happens.

# Let's make it nice for humans: rename from the temporary shareID.date to...
    # If in a git repo, then rename to "name" and assume git handles versioning
    # If not in a git repo, then rename to name.version (or name.updatedAt)

isgitrepo=$(git rev-parse --is-inside-work-tree 2>/dev/null) # "true" if true
version=$(cat -- ${shareID}.${dt}.meta | jq ".brew.version")     # version from the metadata
updatedat=$(cat -- ${shareID}.${dt}.meta | jq -r ".brew.updatedAt") # last update time from metadata

# calculate name if none set
[ -z "$name" ] && name=$(cat -- ${shareID}.${dt}.meta | jq -r ".brew.title")

# rename appropriately
case $isgitrepo in
    true)
        # test for differences.
        #   # note we dont check for meta differences. 
        #   # If changes in the meta are important to you (eg: snippets, authors, published status, theme, or other things), or even just views for statistics, then this code will need updating to suit those needs! 
        if $(diff -q -- "${shareID}.${dt}" "${name}".md >/dev/null) ; then
            # exit0 = no change in markdown. Dump what we got
            rm -- "${shareID}.${dt}.meta" "${shareID}.${dt}"
        else
            # markdown has changed, so let's rename to keep them for posterity
            mv -- "${shareID}.${dt}.meta" "${name}.meta"
            mv -- "${shareID}.${dt}"      "${name}".md
            echo "'$name' updated to version $version (from $updatedat)"
            # todo: consider a `git add` on these files, maybe even a commit with the above echo as the git commit message?!
        fi

        ;;
    *)
        # non-git repos gets per-version/timestamp filenames, and checks for overwriting
        shim="${updatedAt}"   # if you want datestamped filenames
        shim="v${version}"     # if you want version named filenames
        if [ ! -e "$name.$shim" ] ; then
            mv -- "${shareID}.${dt}.meta" "${name}.${shim}.meta"
            mv -- "${shareID}.${dt}"      "${name}.${shim}".md
            echo "Saved '$name.$shim' (version $version from $updatedat)"
        fi
        ;;
esac

