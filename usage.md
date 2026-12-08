docker exec --user=root -it govwifi-acceptance-tests-govwifi-frontend-1 sh

Admin credentials

username: `admin@example.com`
password: `tagged-amount-gotcha`

start: `make build`

Make shell:
```shell
make shell
make shell-valid
make shell-future
make shell-expired
```

Copy certs: `source ./setup.sh`

setup DB: `make admin-db-setup`

Valid TLS:
```shell
eapol_test -a $RADIUS_SERVER_IP -c /usr/src/app/valid-tls.conf   -s testingradiussecret
```

Expired TLS:
```shell
eapol_test -a $RADIUS_SERVER_IP -c /usr/src/app/expired-tls.conf -s testingradiussecret
```

Future TLS:
```shell
eapol_test -a $RADIUS_SERVER_IP -c /usr/src/app/future-tls.conf -s testingradiussecret
```

```