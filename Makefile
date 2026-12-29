# SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
# SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
# SPDX-FileCopyrightText: Copyright Contributors to the Real8:FloorplanUI
# SPDX-License-Identifier: Apache-2.0

# Makefile - real8-floorplan-ui (real8 vertical Flutter package)
#
# Self-contained dev controls for the real8 floorplan package. The consuming
# app (real8-app) resolves it through a path dependency.

SHELL := /bin/bash

.PHONY: help build test lint pub-get format format-check clean

help: ## Show this help
	@echo "real8-floorplan-ui (Real8 vertical Flutter package)"
	@grep -E '^[a-z-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

build: ## Package - built by consuming apps
	@echo "Flutter package - build via real8-app (make build there)"

test: ## Flutter tests
	@flutter test

lint: ## flutter analyze
	@flutter analyze

pub-get: ## flutter pub get
	@flutter pub get

format: ## dart format
	@dart format lib/ test/

format-check: ## dart format --set-exit-if-changed
	@dart format --set-exit-if-changed lib/ test/

clean: ## flutter clean
	@flutter clean
	@rm -rf logs tmp .tmp
