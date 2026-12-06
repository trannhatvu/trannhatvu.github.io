# Run project commands with pinned Node and npm versions
node22 := "npm exec --yes --package=node@22.23.4 --package=npm@10 --call"

# List all available recipes
default:
    @just --list

# Install npm dependencies and the Playwright Chromium browser
install:
    {{node22}} 'npm ci'
    {{node22}} 'npx playwright install chromium'

# Start the hot-reloading Astro development server
dev:
    {{node22}} 'npm run dev'

# Regenerate the Pages CMS configuration from the Astro content schema
pages-config:
    {{node22}} 'npm run pages:config'

# Build and deploy the rendered site to the gh-pages branch
publish:
    {{node22}} 'npm run publish:pages'

# Type-check, build, and run static and browser tests
verify:
    {{node22}} 'npm run check'
    {{node22}} 'npm run build'
    {{node22}} 'npm test'
    {{node22}} 'npm run test:browser'
