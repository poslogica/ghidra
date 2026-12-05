#!/usr/bin/env bash
## ###
# IP: GHIDRA
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
##

#-------------------------------
# Build Docker Image From Source
#-------------------------------

# This builds a container image from this source checkout, without requiring a
# pre-built Ghidra release.  See docker/Dockerfile.source for details.

set -e

if which docker &> /dev/null; then
	echo "Docker installation found"
else
	echo "Docker installation not found. Please install docker."
	exit 1
fi

SCRIPT_FILE="$(readlink -f "$0" 2>/dev/null || readlink "$0" 2>/dev/null || echo "$0")"
SCRIPT_DIR="${SCRIPT_FILE%/*}"

if [ ! -e "$SCRIPT_DIR/../Ghidra/application.properties" ]; then
	echo "ERROR: $SCRIPT_DIR/../Ghidra/application.properties does not exist."
	exit 1
fi

if [ ! -e "$SCRIPT_DIR/../gradlew" ]; then
	echo "ERROR: $SCRIPT_DIR/../gradlew does not exist. This script must be run from a Ghidra source checkout."
	exit 1
fi

# get appropriate tag
get_property() {
	sed -n "s/^$1=//p" "$SCRIPT_DIR/../Ghidra/application.properties" | head -n 1
}
VERSION=$(get_property application.version)
RELEASE=$(get_property application.release.name)

REVISION=$(git -C "$SCRIPT_DIR/.." rev-parse HEAD 2>/dev/null || echo "unknown")

IMAGE=${IMAGE:-ghidra/ghidra:${VERSION}_${RELEASE}}

echo "building image $IMAGE (Ghidra ${VERSION} ${RELEASE}, revision ${REVISION})"
docker build \
	--build-arg GHIDRA_VERSION="${VERSION}_${RELEASE}" \
	--build-arg GHIDRA_REVISION="${REVISION}" \
	-f "$SCRIPT_DIR/Dockerfile.source" \
	-t "$IMAGE" \
	"$SCRIPT_DIR/.." 2>&1 | tee "$SCRIPT_DIR/docker-source.log"
if [ ${PIPESTATUS[0]} != 0 ]; then
	echo "ERROR: Docker Image Build Failed! See docker/docker-source.log to identify build error"
	exit 1
fi
echo "Docker Image built ($IMAGE). See docker/README.md for usage instructions."
exit 0
