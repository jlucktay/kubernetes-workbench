#!/usr/bin/env bash
set -euo pipefail

script_directory="$(cd "$(dirname "${BASH_SOURCE[${#BASH_SOURCE[@]} - 1]}")" &> /dev/null && pwd)"
readonly script_directory

op_inject_values=$(op inject --in-file "$script_directory/values.tmpl.yaml")
op_exit_code=$?

if [[ $op_exit_code -ne 0 ]] || [[ -z $op_inject_values ]]; then
	echo >&2 "error: failed to inject 1Password secrets into values template"

	exit 1
fi

helm repo add tailscale https://pkgs.tailscale.com/helmcharts

helm repo update

helm upgrade \
	--install \
	tailscale-operator \
	tailscale/tailscale-operator \
	--namespace "tailscale" \
	--create-namespace \
	--values - \
	--wait \
	<<< "$op_inject_values"
