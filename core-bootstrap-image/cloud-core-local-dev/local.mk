# Configuration file for cloud-core-local-dev
# This file contains configurable values that can be overridden

# -----------------------------------------------------------------------------
# Installation
# -----------------------------------------------------------------------------

# Parameters used by the script, but not propagated to helm values
CREATE_NAMESPACE ?= true
INSTALL_CRDS ?= true
INSTALL_METRICS_SERVER ?= true
INSTALL_MONITORING ?= false
INSTALL_CONSUL ?= true
CONSUL_ACLS ?= false
CONSUL_STORAGE_CLASS ?= standard
INSTALL_DBAAS ?= true
# install dbaas-operator together with DBaaS
DBAAS_OPERATOR_ENABLED ?= false
INSTALL_MAAS ?= false
INSTALL_ISTIO ?= false
# The agents carry the legacy M2M calls of the core services to DBaaS and MaaS. In the k8s mode the
# core services call DBaaS and MaaS directly, so the agents are left out. The MaaS agent also needs
# INSTALL_MAAS=true.
INSTALL_DBAAS_AGENT ?= $(if $(filter k8s,$(M2M_AUTH_MODE)),false,true)
INSTALL_MAAS_AGENT ?= $(if $(filter k8s,$(M2M_AUTH_MODE)),false,true)
# core-legacy-api serves the config-server API under the Service name config-server, so only one
# of the two can be installed at a time. INSTALL_CONFIG_SERVER=true installs config-server in place
# of core-legacy-api.
INSTALL_CONFIG_SERVER ?= false
INSTALL_CORE_LEGACY_API ?= $(if $(filter true,$(INSTALL_CONFIG_SERVER)),false,true)

# Config files of the components installed by their own makefiles. A relative path is resolved
# against the component's folder.
DBAAS_CONFIG_FILE ?= local.mk
MAAS_CONFIG_FILE ?= local.mk
ISTIO_CONFIG_FILE ?= local.mk
MESH_CONFIG_FILE ?= local.mk

# -----------------------------------------------------------------------------
# Namespaces
# -----------------------------------------------------------------------------

CORE_NAMESPACE ?= core
ORIGIN_NAMESPACE ?= ${CORE_NAMESPACE}
CONSUL_NAMESPACE ?= consul
MONITORING_NAMESPACE ?= monitoring
# Propagated to dbaas-install
PG_NAMESPACE ?= postgres
DBAAS_NAMESPACE ?= dbaas
# Propagated to maas-install
MAAS_NAMESPACE ?= maas
RABBIT_NAMESPACE ?= rabbit
KAFKA_NAMESPACE ?= kafka
# Propagated to istio-install
ISTIO_NAMESPACE ?= istio-system

# -----------------------------------------------------------------------------
# General values
# -----------------------------------------------------------------------------

DEPLOYMENT_SESSION_ID ?= cloud-core-local-dev
SERVICE_MESH_TYPE ?= Core
# M2M authentication mode of the core services: legacy, hybrid (k8s with a fallback to legacy) or k8s.
# DBaaS and MaaS take the same mode unless it is set for them, which tests a core and its
# dependencies in different modes.
M2M_AUTH_MODE ?= legacy
DBAAS_M2M_AUTH_MODE ?= $(M2M_AUTH_MODE)
MAAS_M2M_AUTH_MODE ?= $(M2M_AUTH_MODE)
MONITORING_ENABLED ?= false
# Early mesh, for suites that must see or police every request (needs INSTALL_ISTIO=true); see
# utils/early-mesh.mk. CORE_MESH_EARLY=true puts the core namespace in the mesh, behind its waypoint,
# before Cloud Core is deployed, instead of at the end of deploy-core. MESH_DEPENDENCY_NAMESPACES
# puts these namespaces (comma separated, e.g. dbaas,maas) in the mesh, each behind a waypoint, at
# the end of deploy-dependencies.
CORE_MESH_EARLY ?= false
MESH_DEPENDENCY_NAMESPACES ?=
CONSUL_ENABLED ?= true
CONSUL_SERVICE_NAME ?= consul-server
# Address of Consul for the core services, core-bootstrap, and the connectivity check.
CONSUL_URL ?= http://$(CONSUL_SERVICE_NAME).$(CONSUL_NAMESPACE).$(INGRESS_GATEWAY_CLOUD_PRIVATE_HOST):8500

# -----------------------------------------------------------------------------
# DBaaS
# -----------------------------------------------------------------------------

DBAAS_SERVICE_NAME ?= dbaas-aggregator

# -----------------------------------------------------------------------------
# MaaS
# -----------------------------------------------------------------------------

KAFKA_INSTANCES ?= kafka-1
# An empty value skips the rabbit installation
RABBIT_INSTANCES ?= 

# -----------------------------------------------------------------------------
# Core service sources
# -----------------------------------------------------------------------------
#
# The core services are taken from the monorepo this installer is part of: their charts from its
# checkout, and their images from ghcr.io under the tag of a monorepo branch, with / replaced by _
# and in lower case. How each tag is chosen is described in "BRANCH AND IMAGE TAG RESOLUTION" in
# the main Makefile.
#
# MONOREPO_BRANCH is the monorepo branch to install. It defaults to the branch of the checkout, and
# must be set on a detached HEAD, such as the merge commit that a pull request build checks out.
#
# BASELINE_BRANCH is the branch whose images replace those that MONOREPO_BRANCH has not built: main,
# or the tmp-lts/* branch a pull request targets. The core service images do not use it when
# MONOREPO_BRANCH is main or a tmp-lts/* branch, which have every image.
BASELINE_BRANCH ?= main
#
# The image tag of a single service can be set from outside (make VAR=..., or the environment):
#
#   Service             Image tag variable
#   facade-operator     FACADE_OPERATOR_TAG
#   ingress-gateway     INGRESS_GATEWAY_TAG
#   control-plane       CONTROL_PLANE_TAG
#   paas-mediation      PAAS_MEDIATION_TAG
#   dbaas-agent         DBAAS_AGENT_TAG
#   maas-agent          MAAS_AGENT_TAG
#   site-management     SITE_MANAGEMENT_TAG
#   core-bootstrap      CORE_BOOTSTRAP_TAG
#   cr-synchronizer     CR_SYNCHRONIZER_TAG
#   core-operator       CORE_OPERATOR_TAG     latest of its former package by default
#   core-legacy-api     CORE_LEGACY_API_TAG   latest of its former package by default
#   config-server       CONFIG_SERVER_TAG     follows CONFIG_SERVER_BRANCH, see below
#
# config-server still lives in its own repository. It is cloned at CONFIG_SERVER_BRANCH when set,
# else at TEST_BRANCH when that repository has the branch, else at main. An explicit branch must
# exist, or make stops with an error.
#
# TEST_BRANCH has no default. Besides config-server, it applies to the components below.
#
# The components below fall back to the version pinned in dependencies.mk, not to BASELINE_BRANCH.
# Their ref is taken from TEST_BRANCH when it is set, differs from BASELINE_BRANCH and exists in the
# component's repository (not for maas), and an explicit value wins over both. See "DEPENDENCY REFS"
# in the main Makefile.
#
#   Component           Ref variable                    Image tag variable
#   dbaas-aggregator    DBAAS_REPO_BRANCH               DBAAS_TAG
#   istio               ISTIO_REPO_BRANCH               -
#   core-mesh-config    CORE_MESH_CONFIG_REPO_BRANCH    -
#   maas                MAAS_BRANCH                     TAG, derived in the maas makefile
#
# These refs are a branch or a tag, not a commit sha.
#
# Where each value comes from (set explicitly, MONOREPO_BRANCH, BASELINE_BRANCH, TEST_BRANCH, a pin,
# a former package or derived) is printed as a Markdown table by "make resolved-refs", which install
# runs first. RESOLVED_REFS_FILE names a file to append the table to, for example
# $GITHUB_STEP_SUMMARY.
#
# DBAAS_TAG is either set explicitly or follows DBAAS_REPO_BRANCH. The MaaS image tag follows
# MAAS_BRANCH the same way, and is derived by the maas makefile. In both cases the tag is latest for
# main, <branch>-snapshot for another branch, and the tag itself for a tag such as v6.15.1.

# -----------------------------------------------------------------------------
# Core services
# -----------------------------------------------------------------------------

INGRESS_GATEWAY_CLOUD_PUBLIC_HOST ?= svc.cluster.local
INGRESS_GATEWAY_CLOUD_PRIVATE_HOST ?= svc.cluster.local
CONFIG_SERVER_CONSUL_ENABLED ?= false

# -----------------------------------------------------------------------------
# Images
# -----------------------------------------------------------------------------
#
# The image of a service is <SERVICE>_IMAGE_REPOSITORY:<SERVICE>_TAG, the tag being resolved as
# described in "Core service sources" above. The repository is passed to the service's chart as
# IMAGE_REPOSITORY. Before anything is installed, "make resolved-refs" prints the resolved
# branches and tags, then looks every image up in ghcr.io and marks the ones that do not exist; the
# install stops after that report if any is missing. CHECK_IMAGES=false turns the lookup off, for
# example for images that are not public.

CHECK_IMAGES ?= true

# Core services built in the monorepo
FACADE_OPERATOR_IMAGE_REPOSITORY ?= ghcr.io/netcracker/tmp-qubership-core-facade-operator
INGRESS_GATEWAY_IMAGE_REPOSITORY ?= ghcr.io/netcracker/tmp-qubership-core-ingress-gateway
CONTROL_PLANE_IMAGE_REPOSITORY ?= ghcr.io/netcracker/tmp-qubership-core-control-plane
PAAS_MEDIATION_IMAGE_REPOSITORY ?= ghcr.io/netcracker/tmp-qubership-core-paas-mediation
DBAAS_AGENT_IMAGE_REPOSITORY ?= ghcr.io/netcracker/tmp-qubership-core-dbaas-agent
MAAS_AGENT_IMAGE_REPOSITORY ?= ghcr.io/netcracker/tmp-qubership-core-maas-agent
SITE_MANAGEMENT_IMAGE_REPOSITORY ?= ghcr.io/netcracker/tmp-qubership-core-site-management
# Not built in the monorepo yet: their former packages
CORE_OPERATOR_IMAGE_REPOSITORY ?= ghcr.io/netcracker/qubership-core-core-operator
CORE_LEGACY_API_IMAGE_REPOSITORY ?= ghcr.io/netcracker/qubership-mini-core-core-legacy-api
# Built in its own repository
CONFIG_SERVER_IMAGE_REPOSITORY ?= ghcr.io/netcracker/qubership-core-config-server

# Images built from core-bootstrap-image/ of the monorepo. The full image name can be overridden
# as a whole with CORE_BOOTSTRAP_IMAGE and CR_SYNCHRONIZER_IMAGE.
CORE_BOOTSTRAP_IMAGE_REPOSITORY ?= ghcr.io/netcracker/tmp-core-bootstrap
CORE_BOOTSTRAP_IMAGE ?= $(CORE_BOOTSTRAP_IMAGE_REPOSITORY):$(CORE_BOOTSTRAP_TAG)
CR_SYNCHRONIZER_IMAGE_REPOSITORY ?= ghcr.io/netcracker/tmp-cr-synchronizer
CR_SYNCHRONIZER_IMAGE ?= $(CR_SYNCHRONIZER_IMAGE_REPOSITORY):$(CR_SYNCHRONIZER_TAG)

# DBaaS and MaaS install their own images, from the value files of their makefiles. These are the
# repositories those files use, listed here only for the image check.
DBAAS_IMAGE_REPOSITORY ?= ghcr.io/netcracker/qubership-dbaas
DBAAS_VALIDATION_IMAGE_REPOSITORY ?= ghcr.io/netcracker/qubership-dbaas-validation-image
MAAS_IMAGE_REPOSITORY ?= ghcr.io/netcracker/qubership-maas

# -----------------------------------------------------------------------------
# Core bootstrap
# -----------------------------------------------------------------------------

CORE_CONFIG_MAAS_ENABLED ?= false
# follows MAAS_NAMESPACE: MaaS is reached in the namespace it is installed in
CORE_CONFIG_MAAS_INTERNAL_ADDRESS ?= http://maas-service.$(MAAS_NAMESPACE):8080
