# Dependency versions for cloud-core-local-dev.
#
# Each variable pins the ref of a platform-level dependency (as opposed to the core services
# themselves, see local.mk) that this installer line is designed to work with. A tmp-lts/* branch of
# the monorepo should pin these to whatever it shipped with, instead of tracking each
# dependency's main.
#
# A ref is resolved in this order, see "BRANCH AND IMAGE TAG RESOLUTION" in the Makefile:
#   1. a value set from outside (make VAR=..., or the environment);
#   2. TEST_BRANCH (by default the branch of the monorepo checkout), if it is not main and the
#      dependency's repository has a branch of that name;
#   3. the pin below.
# The pin, not BASELINE_BRANCH, is the fallback: these repositories have no tmp-lts/* branches.
#
# A pin and an explicit value are a branch or a tag, not a commit sha. TEST_BRANCH is a branch only.
#
# To take a dependency from main in a pipeline, pass it on the command line instead of editing this
# file, for example a nightly run: DBAAS_REPO_BRANCH=main ISTIO_REPO_BRANCH=main MAAS_BRANCH=main.
#
# Renovate keeps the pins up to date. The "# renovate:" line above a pin names the GitHub repository
# whose release tags it follows; keep that line directly above the variable, see renovate.json.

# -----------------------------------------------------------------------------
# DBaaS
# -----------------------------------------------------------------------------

# qubership-dbaas: the bootstrap scripts and charts, and the image tag of dbaas-aggregator, which
# follows the ref. qubership-dbaas is released with semver tags, so the pin is a release tag.
# renovate: datasource=github-tags depName=Netcracker/qubership-dbaas
DBAAS_REPO_BRANCH ?= v6.17.2

# -----------------------------------------------------------------------------
# MaaS
# -----------------------------------------------------------------------------

# qubership-maas: the charts, and the MaaS image tag, which the maas makefile derives from the ref:
# latest for main, the tag itself for a tag such as v5.6.2, <branch>-snapshot for another branch.
# renovate: datasource=github-tags depName=Netcracker/qubership-maas
MAAS_BRANCH ?= v5.7.5

# -----------------------------------------------------------------------------
# Istio
# -----------------------------------------------------------------------------

# qubership-istio: the Istio distribution and configuration. Its release tags have no v prefix.
# renovate: datasource=github-tags depName=Netcracker/qubership-istio
ISTIO_REPO_BRANCH ?= 1.7.0

# -----------------------------------------------------------------------------
# Consul
# -----------------------------------------------------------------------------

# qubership-consul: the Consul chart, installed from the archive of this release; TEST_BRANCH does not apply.
# renovate: datasource=github-tags depName=Netcracker/qubership-consul
CONSUL_VERSION ?= 0.15.8
