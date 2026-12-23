# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

import unittest

import app


class MutatingRouteAuthorizationTests(unittest.TestCase):
    def setUp(self):
        app.app.config['TESTING'] = True
        self.client = app.app.test_client()

    def test_add_datasource_rejects_non_loopback_request(self):
        response = self.client.post(
            '/encryptcredential/adddatasource',
            json={'data': {}},
            environ_base={'REMOTE_ADDR': '203.0.113.10'},
        )

        self.assertEqual(response.status_code, 403)

    def test_update_datasource_rejects_non_loopback_request(self):
        response = self.client.put(
            '/encryptcredential/updatedatasource',
            json={'data': {}},
            environ_base={'REMOTE_ADDR': '203.0.113.10'},
        )

        self.assertEqual(response.status_code, 403)

    def test_add_datasource_allows_loopback_request(self):
        response = self.client.post(
            '/encryptcredential/adddatasource',
            json={'data': {}},
            environ_base={'REMOTE_ADDR': '127.0.0.1'},
        )

        self.assertNotEqual(response.status_code, 403)

    def test_update_datasource_allows_loopback_request(self):
        response = self.client.put(
            '/encryptcredential/updatedatasource',
            json={'data': {}},
            environ_base={'REMOTE_ADDR': '127.0.0.1'},
        )

        self.assertNotEqual(response.status_code, 403)

    def test_add_datasource_allows_other_loopback_request(self):
        response = self.client.post(
            '/encryptcredential/adddatasource',
            json={'data': {}},
            environ_base={'REMOTE_ADDR': '127.0.0.2'},
        )

        self.assertNotEqual(response.status_code, 403)


if __name__ == '__main__':
    unittest.main()
