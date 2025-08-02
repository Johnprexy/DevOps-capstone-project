import unittest
import json
from app import app

class TestApp(unittest.TestCase):
    
    def setUp(self):
        self.app = app.test_client()
        self.app.testing = True

    def test_home_page(self):
        """Test home page loads successfully"""
        response = self.app.get('/')
        self.assertEqual(response.status_code, 200)
        self.assertIn(b'DevOps Capstone Project', response.data)

    def test_health_endpoint(self):
        """Test health endpoint returns valid JSON"""
        response = self.app.get('/health')
        self.assertEqual(response.status_code, 200)
        
        data = json.loads(response.data)
        self.assertIn('status', data)
        self.assertIn('timestamp', data)
        self.assertIn('hostname', data)
        self.assertIn('version', data)
        self.assertEqual(data['status'], 'healthy')

    def test_metrics_endpoint(self):
        """Test metrics endpoint returns system information"""
        response = self.app.get('/metrics')
        self.assertEqual(response.status_code, 200)
        
        data = json.loads(response.data)
        self.assertIn('cpu_usage_percent', data)
        self.assertIn('memory_usage_percent', data)
        self.assertIn('memory_total_gb', data)
        self.assertIn('disk_usage_percent', data)
        self.assertIn('disk_total_gb', data)
        
        # Verify metrics are reasonable values
        self.assertGreaterEqual(data['cpu_usage_percent'], 0)
        self.assertLessEqual(data['cpu_usage_percent'], 100)
        self.assertGreaterEqual(data['memory_usage_percent'], 0)
        self.assertLessEqual(data['memory_usage_percent'], 100)

if __name__ == '__main__':
    unittest.main()