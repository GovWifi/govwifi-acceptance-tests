#!/bin/sh
#
# Set up the shell environment to run the test utilities. This will set the
# radius server IP and recover the certs we need for eapol_test
#
export CLIENT_LOCATION_IP_ADDRESS=$(getent hosts local-dev | awk '{print $1}')
echo "CLIENT_LOCATION_IP_ADDRESS=$CLIENT_LOCATION_IP_ADDRESS"

export CLIENT_LOCATION_IP_ADDRESS_VALID=$(getent hosts local-dev-valid | awk '{print $1}')
echo "CLIENT_LOCATION_IP_ADDRESS_VALID=$CLIENT_LOCATION_IP_ADDRESS_VALID"

export CLIENT_LOCATION_IP_ADDRESS_FUTURE=$(getent hosts local-dev-future | awk '{print $1}')
echo "CLIENT_LOCATION_IP_ADDRESS_FUTURE=$CLIENT_LOCATION_IP_ADDRESS_FUTURE"

export CLIENT_LOCATION_IP_ADDRESS_EXPIRED=$(getent hosts local-dev-expired | awk '{print $1}')
echo "CLIENT_LOCATION_IP_ADDRESS_EXPIRED=$CLIENT_LOCATION_IP_ADDRESS_EXPIRED"


bundle exec rails runner /tmp/admin_database_configuration.rb $CLIENT_LOCATION_IP_ADDRESS $CLIENT_LOCATION_IP_ADDRESS_VALID $CLIENT_LOCATION_IP_ADDRESS_FUTURE $CLIENT_LOCATION_IP_ADDRESS_EXPIRED
