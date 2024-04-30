#!/bin/bash

# v0.2.6

# ##############
# # Exit Codes #
# ##############
#  0 = All good
#  1 = No getopt
#  2 = getopt - parameter error
#  3 = Error while getting parameters
#  4 = No brews passed
#  5 = Save location doesn't exist
#  6 = Time format not recognized
#  7 = Can't create brewfolder
#  8 = Can't create directory in default location
#  9 = Can't write to filename.md
# 10 = One or more brews don't exist
# 11 = One or more brews couldn't be downloaded
# 21 = 10+11

# #############
# # Functions #
# #############
talk() {
	if [[ $silent -ne 1 ]]; then
		printf "$@"
	fi
}

checkIfBrewExists() {
	if curl --output /dev/null --silent --head --fail "${WEBSITE}$1"; then
		echo "1"
	else
		echo "0"
	fi
}

downloadBrew() {
	brew=$(curl ${WEBSITE}$1 -s)
	echo "$brew"
}

cleanUpBrew() {
	brew="$1"
	prefix="<code><pre style=\"white-space: pre-wrap;\">"
	suffix="</pre></code>"
	brew=${brew#"$prefix"}
	brew=${brew%"$suffix"}
	brew=${brew//&gt;/>}
	brew=${brew//&lt;/<}
	echo "$brew"
}

cleanUpBrew2() {
	echo "$1" | sed -e '
		s/<code><pre style=\"white-space: pre-wrap;\">//g ; 
		s/&gt;/>/g ;
		s/&lt;/</g ;
		s/<\/pre><\/code>//g'
}

# ######################
# # Prompt Colorcoding #
# ######################
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

# ######################
# # Parameter Handling #
# ######################
numberOfArgs=$#

# saner programming env: these switches turn some bugs into errors
set -o noclobber -o nounset -o pipefail

! getopt --test > /dev/null 
if [[ ${PIPESTATUS[0]} -ne 4 ]]; then
	printf "Checking getopt..................................."
	printf "[ ${RED}Error${NC} ]\n"
	printf "\t'getopt --test' failed, exiting...\n\n"
	exit 1
fi

OPTIONS=hsl:d:b:
LONGOPTS=help,silent,location:,dateformat:,brew:

# -use ! and PIPESTATUS to get exit code with errexit set
# -temporarily store output to be able to check for errors
# -activate quoting/enhanced mode (e.g. by writing out “--options”)
# -pass arguments only via   -- "$@"   to separate them correctly
! PARSED=$(getopt --options=$OPTIONS --longoptions=$LONGOPTS --name "$0" -- "$@")

if [[ ${PIPESTATUS[0]} -ne 0 ]]; then
	# e.g. return value is 1
	#  then getopt has complained about wrong arguments to stdout
	printf "getopt: Checking arguments........................"
	printf "[ ${RED}Error${NC} ]\n"
	printf "\tSee --help for more.\n"
	printf "\tExiting...\n\n"
	exit 2
fi

# read getopt’s output this way to handle the quoting right:
eval set -- "$PARSED"

SCRIPT=$(readlink -f "$0")
SCRIPTPATH=$(dirname "$SCRIPT")
savelocation="${SCRIPTPATH}/backups/"
DEFAULTLOCATION="${SCRIPTPATH}/backups/"
dateformat="%Y%m%d_%H%M%S"
brews=()
silent=0
showhelp=0

# now enjoy the options in order and nicely split until we see --
while true; do
	case "$1" in
		-l|--location)
			savelocation="$2"
			shift 2
			;;
		-d|--dateformat)
			dateformat="$2"
			shift 2
			;;
		-b|--brew)
			brews+=("$2")
			shift 2
			;;
		-s|--silent)
			silent=1
			shift
			;;
		-h|--help)
			showhelp=1
			shift
			;;
		--)
			shift
			break
			;;
		*)
			printf "Something, somewhere, went terribly wrong.\nPlease contact u/Thurse on reddit and give a description of what you were doing.\nExiting...\n\n"
			exit 3
			;;
	esac
done

# Display help
if [ $showhelp -eq 1 ]; then
	printf "Usage:\n"
	printf " ./backupBrews.sh [ -s ] -b [BrewName::]BrewId [ -b [BrewName::]BrewId -b [BrewName::]BrewId ...] [ -d %%dateformat ] [ -l /some/folder/ ]\n"
	printf " ./backupBrews.sh [ --silent ] --brew [BrewName::]BrewId [ --brew [BrewName::]BrewId --brew [BrewName::]BrewId ...] [ --dateformat %%dateformat ] [ --location /some/folder/ ]\n\n"
	
	printf "Mandatory arguments to long options are mandatory for short options too.\n\n"

	printf "Mandatory options:\n"
	printf " -b|--brew [BrewName::]BrewId\t\tThe brew you want to back up.\n"
	printf "\t\t\t\t\t BrewId is the part of the share URL after the last '/':\n"
	printf "\t\t\t\t\t https://homebrewery.naturalcrit.com/share/YOURBREWID\n"
	printf "\t\t\t\t\t BrewName is optional, but should be short and contain no special characters.\n"
	printf "\t\t\t\t\t If you want to use spaces, put the name in quotes, like \"Test brew\"::a1B2c3.\n"
	printf "\t\t\t\t\t Spaces are replaced with _ when saving.\n"
	printf "\t\t\t\t\t If no BrewName is given, BrewName will be BrewId.\n"
	printf "\t\t\t\t\t You can save multiple brews at once using multiple -b|--brew parameters:\n"
	printf "\t\t\t\t\t ./backupBrews.sh -b FirstBrew::a1B2c3 -b SecondBrew::D4e5f6 -b jU5t1D\n\n"
	
	printf "Optional options:\n"
	printf " -s|--silent\t\t\t\tShut up the thing.\n"
	printf "\t\t\t\t\t If you use silent mode, no output will be sent to the default terminal.\n"
	printf "\t\t\t\t\t You can get the exit status afterwards with 'echo \$?'.\n"
	printf "\t\t\t\t\t Exitcodes are:\n"
	printf "\t\t\t\t\t   0 = All good\n"
	printf "\t\t\t\t\t   1 = No getopt\n"
	printf "\t\t\t\t\t   2 = getopt - parameter error\n"
	printf "\t\t\t\t\t   3 = Error while getting parameters\n"
	printf "\t\t\t\t\t   4 = No brews passed\n"
	printf "\t\t\t\t\t   5 = Save location doesn't exist\n"
	printf "\t\t\t\t\t   6 = Date format not recognized\n"
	printf "\t\t\t\t\t   7 = Can't create brewfolder\n"
	printf "\t\t\t\t\t   8 = Can't create directory in default location\n"
	printf "\t\t\t\t\t   9 = Can't write to filename.md\n"
	printf "\t\t\t\t\t  10 = One or more brews don't exist\n"
	printf "\t\t\t\t\t  11 = One or more brews couldn't be downloaded\n"
	printf "\t\t\t\t\t  21 = 10+11\n\n"

	printf " -d|--dateformat %%dateformat\t\tDetermines the timestamp format for the file the brew will be saved in.\n"
	printf "\t\t\t\t\t If no format is given, default format is %%Y%%m%%d_%%H%%M%%S.\n"
	printf "\t\t\t\t\t See 'date --help' for info on formatting.\n\n"

	printf " -l|--location /some/folder/\t\tLocation where the brew should be saved.\n" 
	printf "\t\t\t\t\t Default location is ./backups/\n"
	printf "\t\t\t\t\t A folder will be created for each brew at the given location.\n"
	printf "\t\t\t\t\t Brews are saved to /some/folder/BrewName/BrewName_\$dateformat.md\n\n"
	exit 0
fi

# check if at least one brew has been passed as argument
if [[ $numberOfArgs -lt 2 ]] || [[ ${#brews[@]} -eq 0 ]]; then
	printf "Checking arguments (again...)....................."
	printf "[ ${RED}Error${NC} ]\n"
	printf "\tAt least one -b|--brew parameter is required.\n"
	printf "\tSee --help for more.\n"
	printf "\tExiting...\n\n"
	exit 4
fi

# Check if save location exists. 
# If no directory has been given, we create a folder in the current script location.
# If a directory has been given but it doesn't exist, we exit... not about to fiddle with making folders someplace i may have no business being...
talk "Checking save location............................"

# Check if the directory has a / at the end... if not, we add one, makes things easier later
regex='\/$'
if [[ ! "${savelocation}" =~ $regex ]]; then
	savelocation+="/"
fi

if [ ! -d "${savelocation}" ]; then
	if [[ "${savelocation}" == "$DEFAULTLOCATION" ]]; then
		talk "[ ${YELLOW}Warning${NC} ]\n"
		talk "\t$DEFAULTLOCATION doesn't exist.\n"
		talk "Creating default save location...................."

		mkdir "${DEFAULTLOCATION}" 2>/dev/null
		if [ $? -ne 0 ]; then
			talk "[ ${RED}Error${NC} ]\n"
			talk "\tError: Cannot create ${DEFAULTLOCATION}\n"
			talk "\tCheck permissions before trying again.\n"
			talk "\tExiting...\n\n"
			exit 8
		fi
	else
		talk "[ ${RED}Error${NC} ]\n"
		talk "\t${savelocation} doesn't exist.\n"
		talk "\tExiting...\n\n"
		exit 5
	fi
fi
talk "[ ${GREEN}Ok${NC} ]\n"

# Check date format...
# Not much to do here, date takes basically anything ... 
# if you just give a string with no %, it just returns that string ...
talk "Checking date format.............................."

$(date +"$dateformat" > /dev/null)
if [[ $? -ne 0 ]]; then
	talk "[ ${RED}Error${NC} ]\n"
	talk "\tError while checking the date format.\n"
	talk "\tSee 'date --help' for info on formatting.\n\n"
	talk "\tExiting...\n\n"
	exit 6
fi
talk "[ ${GREEN}Ok${NC} ]\n"

# ########
# # MAIN #
# ########
TIMESTAMP=$(date +"$dateformat")
TIMESTAMP=${TIMESTAMP//[[:space:]]/_}
WEBSITE="https://homebrewery.naturalcrit.com/source/"
brewname=""
brewid=""
brew=""
filename=""
exitcode=0
isBrewReal=0

for i in "${brews[@]}"
do

	# Format check
	regex='(.*)::(.*)'
	if [[ $i =~ $regex ]]; then
		brewname=${BASH_REMATCH[1]}
		brewid=${BASH_REMATCH[2]}
		brewname=${brewname//[ \/\\:]/_} # Clean up some special characters. Everything else should be ok to use, can't remember off the top of my head ...
	else
		brewname=$i
		brewid=$i
	fi

	talk "\n##### $brewname #####\n"
	talk "Checking brew....................................."
	isBrewReal=$(checkIfBrewExists "$brewid")

	if [[ $isBrewReal -eq 1 ]]; then
		isBrewReal=0 # reset for the next run
		talk "[ ${GREEN}Ok${NC} ]\n"

		talk "Downloading brew.................................."
		brew=$(downloadBrew "$brewid")

		if [ -z "$brew" ]; then
			talk "[ ${RED}Error${NC} ]\n"
			talk "\tCouldn't get brew!\n\n"
			brew="" # reset for the next run
			
			# if exitcode 10 (brew doesn't exist) already happened,
			# we preserve that and give out the new exitcode 21
			if [[ $exitcode -eq 10 ]]; then
				exitcode=21
			else
				exitcode=11
			fi
		else
			talk "[ ${GREEN}Ok${NC} ]\n"
			
			
			checkSED=`command -v sed`
			resultSED=$?
			if [ $resultSED -ne 0 ]; then
				talk "Checking for sed command.........................."
				talk "[ ${YELLOW}Warning${NC} ]\n"
				talk "\t'sed' not found on server, using slower method\n"
			fi
			
			
			talk "Cleaning up brew (this may take a while).........."

			timeBefore=$(date +"%s")
			
			if [ $resultSED -ne 0 ]; then
				brew=$(cleanUpBrew "$brew")
			else
				brew=$(cleanUpBrew2 "$brew")
			fi
			
			timeAfter=$(date +"%s")
			totalTime=$((timeAfter-timeBefore))

			talk "[ ${GREEN}Ok${NC} ]\n"
			talk "\tClean up took $totalTime second(s)\n"

			filename="${brewname}_${TIMESTAMP}.md"
			filename=${filename//[[:space:]]/_} # there should be no spaces in this thing, but it doesn't hurt to check anyway...
			completelocation="${savelocation}${brewname}"

			# if the brewname folder doesnt exist in the savelocation, we create it... or give an error and exit if we can't
			if [ ! -d "${completelocation}" ]; then
				talk "Creating folder..................................."
				mkdir "${completelocation}" 2>/dev/null

				if [ $? -ne 0 ]; then
					talk "[ ${RED}Error${NC} ]\n"
					talk "\tError: Cannot create ${completelocation}.\n"
					talk "\tCheck permissions before trying again.\n"
					talk "\tExiting...\n\n"
					exit 7
				fi

				talk "[ ${GREEN}Ok${NC} ]\n"
			fi

			talk "Writing to file..................................."
			{
				echo "$brew" > "${completelocation}/${filename}";
			} &> /dev/null

			if [ $? -ne 0 ]; then
				talk "[ ${RED}Error${NC} ]\n"
				talk "\tError: Cannot write to ${completelocation}/${filename}.\n"
				talk "\tCheck if the file already exists.\n"
				talk "\tAlso check permissions before trying again.\n"
				talk "\tExiting...\n"
				exit 9
			fi

			talk "[ ${GREEN}Ok${NC} ]\n"
			brew="" # reset for the next run
		fi
	else
		talk "[ ${RED}Error${NC} ]\n"
		talk "\tBrew $brewname doesn't exist!\n"

		# if exitcode 11 (couldn't download brew) already happened,
		# we preserve that and give out the new exitcode 21
		if [[ $exitcode -eq 11 ]]; then
			exitcode=21
		else
			exitcode=10
		fi
	fi
done

talk "\n"
exit $exitcode
