#!/bin/bash

# This script manages the mealie container as a user systemd service.

PROJECT_ROOT="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
SERVICE_NAME="mealie.service"
USER_SERVICE_FOLDER=~/.config/systemd/user

show_help() {
    echo "Usage: $0 [setup|remove|status]"
    echo "  setup   - Installs, enables and starts the service"
    echo "  remove  - Stops and removes the service"
    echo "  status  - Shows the current status of the service"
}

setup() {
    echo "Setting up mealie service..."

    echo "Installing systemd unit file..."
    mkdir -p "$USER_SERVICE_FOLDER"
    cat > "$USER_SERVICE_FOLDER/$SERVICE_NAME" <<EOF
[Unit]
Description=Mealie (docker compose)

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=$PROJECT_ROOT
# the docker daemon may not be up yet when lingering user units start at boot
ExecStartPre=/bin/sh -c 'until /usr/bin/docker info >/dev/null 2>&1; do sleep 2; done'
ExecStart=/usr/bin/docker compose -f docker-compose.yml up -d
ExecStop=/usr/bin/docker compose -f docker-compose.yml down
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=default.target
EOF

    echo "Reloading systemd daemon..."
    systemctl --user daemon-reload

    echo "Enabling and starting $SERVICE_NAME..."
    systemctl --user enable "$SERVICE_NAME"
    systemctl --user start "$SERVICE_NAME"

    # without lingering the service only runs while you are logged in
    loginctl enable-linger "$USER"
}

remove() {
    echo "Removing mealie service..."

    if systemctl --user is-active --quiet "$SERVICE_NAME"; then
        echo "Stopping $SERVICE_NAME"
        systemctl --user stop "$SERVICE_NAME"
    fi

    if systemctl --user is-enabled --quiet "$SERVICE_NAME"; then
        echo "Disabling $SERVICE_NAME"
        systemctl --user disable "$SERVICE_NAME"
    fi

    echo "Removing systemd unit file..."
    rm -f "$USER_SERVICE_FOLDER/$SERVICE_NAME"

    echo "Reloading systemd daemon..."
    systemctl --user daemon-reload
    echo "Service has been removed."
}

status() {
    echo "--- Mealie Service Status ---"
    systemctl --user status "$SERVICE_NAME" --no-pager
    echo "-----------------------------"
}

case "$1" in
    setup)
        setup
        ;;
    remove)
        remove
        ;;
    status)
        status
        ;;
    *)
        show_help
        exit 1
        ;;
esac
