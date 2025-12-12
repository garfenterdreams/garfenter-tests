/**
 * Garfenter Product Configuration
 *
 * Defines all 12 products with their URLs, ports, health endpoints, and credentials
 */

export interface ProductConfig {
  name: string;
  displayName: string;
  subdomain: string;
  port: number;
  healthEndpoint: string;
  loginPath?: string;
  technology: string;
  database: 'postgresql' | 'mysql';
  defaultCredentials: {
    type: 'email' | 'username';
    username: string;
    password: string;
  };
  usesHTTPS?: boolean;
}

export const PRODUCTS: Record<string, ProductConfig> = {
  tienda: {
    name: 'tienda',
    displayName: 'Garfenter Tienda',
    subdomain: 'tienda',
    port: 8000,
    healthEndpoint: '/health/',
    technology: 'Django/Saleor',
    database: 'postgresql',
    defaultCredentials: {
      type: 'email',
      username: process.env.ADMIN_EMAIL || 'admin@garfenter.com',
      password: process.env.ADMIN_PASSWORD || 'Garfenter2024!',
    },
  },
  mercado: {
    name: 'mercado',
    displayName: 'Garfenter Mercado',
    subdomain: 'mercado',
    port: 9000,
    healthEndpoint: '/api',
    technology: 'Node.js/Spurt',
    database: 'mysql',
    defaultCredentials: {
      type: 'email',
      username: process.env.ADMIN_EMAIL || 'admin@garfenter.com',
      password: process.env.ADMIN_PASSWORD || 'Garfenter2024!',
    },
  },
  pos: {
    name: 'pos',
    displayName: 'Garfenter POS',
    subdomain: 'pos',
    port: 80,
    healthEndpoint: '/',
    loginPath: '/',
    technology: 'PHP/OpenSourcePOS',
    database: 'mysql',
    defaultCredentials: {
      type: 'username',
      username: process.env.POS_USERNAME || 'admin',
      password: process.env.POS_PASSWORD || 'Garfenter2024!',
    },
  },
  contable: {
    name: 'contable',
    displayName: 'Garfenter Contable',
    subdomain: 'contable',
    port: 3000,
    healthEndpoint: '/api/health',
    technology: 'Node.js/Bigcapital',
    database: 'postgresql',
    defaultCredentials: {
      type: 'email',
      username: process.env.ADMIN_EMAIL || 'admin@garfenter.com',
      password: process.env.ADMIN_PASSWORD || 'Garfenter2024!',
    },
  },
  erp: {
    name: 'erp',
    displayName: 'Garfenter ERP',
    subdomain: 'erp',
    port: 8069,
    healthEndpoint: '/web/health',
    loginPath: '/web/login',
    technology: 'Python/Odoo',
    database: 'postgresql',
    defaultCredentials: {
      type: 'email',
      username: process.env.ADMIN_EMAIL || 'admin@garfenter.com',
      password: process.env.ADMIN_PASSWORD || 'Garfenter2024!',
    },
  },
  clientes: {
    name: 'clientes',
    displayName: 'Garfenter Clientes',
    subdomain: 'clientes',
    port: 3000,
    healthEndpoint: '/healthz',
    technology: 'Node.js/Twenty',
    database: 'postgresql',
    defaultCredentials: {
      type: 'email',
      username: process.env.ADMIN_EMAIL || 'admin@garfenter.com',
      password: process.env.ADMIN_PASSWORD || 'Garfenter2024!',
    },
  },
  inmuebles: {
    name: 'inmuebles',
    displayName: 'Garfenter Inmuebles',
    subdomain: 'inmuebles',
    port: 3000,
    healthEndpoint: '/api/_health',
    technology: 'Node.js/Condo',
    database: 'postgresql',
    defaultCredentials: {
      type: 'email',
      username: process.env.ADMIN_EMAIL || 'admin@garfenter.com',
      password: process.env.ADMIN_PASSWORD || 'Garfenter2024!',
    },
  },
  campo: {
    name: 'campo',
    displayName: 'Garfenter Campo',
    subdomain: 'campo',
    port: 80,
    healthEndpoint: '/',
    loginPath: '/user/login',
    technology: 'PHP/Drupal/farmOS',
    database: 'postgresql',
    defaultCredentials: {
      type: 'username',
      username: process.env.CAMPO_USERNAME || 'admin',
      password: process.env.CAMPO_PASSWORD || 'Garfenter2024!',
    },
  },
  banco: {
    name: 'banco',
    displayName: 'Garfenter Banco',
    subdomain: 'banco',
    port: 8443,
    healthEndpoint: '/fineract-provider/actuator/health',
    usesHTTPS: true,
    technology: 'Java/Fineract',
    database: 'mysql',
    defaultCredentials: {
      type: 'username',
      username: process.env.BANCO_USERNAME || 'mifos',
      password: process.env.BANCO_PASSWORD || 'Garfenter2024!',
    },
  },
  salud: {
    name: 'salud',
    displayName: 'Garfenter Salud',
    subdomain: 'salud',
    port: 8080,
    healthEndpoint: '/garfenter-salud/faces/index.xhtml',
    technology: 'Java/HMIS',
    database: 'mysql',
    defaultCredentials: {
      type: 'username',
      username: process.env.SALUD_USERNAME || 'admin',
      password: process.env.SALUD_PASSWORD || 'Garfenter2024!',
    },
  },
  educacion: {
    name: 'educacion',
    displayName: 'Garfenter Educacion',
    subdomain: 'educacion',
    port: 3000,
    healthEndpoint: '/health_check',
    loginPath: '/login/canvas',
    technology: 'Ruby/Canvas',
    database: 'postgresql',
    defaultCredentials: {
      type: 'email',
      username: process.env.ADMIN_EMAIL || 'admin@garfenter.com',
      password: process.env.ADMIN_PASSWORD || 'Garfenter2024!',
    },
  },
  news: {
    name: 'news',
    displayName: 'Garfenter Noticias',
    subdomain: 'news',
    port: 80,
    healthEndpoint: '/',
    technology: 'Astro/Static',
    database: 'postgresql',
    defaultCredentials: {
      type: 'email',
      username: 'public',
      password: 'public',
    },
  },
};

/**
 * Get product URL based on environment
 * @param productName - Product key (e.g., 'tienda', 'erp')
 * @param path - Optional path to append
 * @returns Full URL for the product
 */
export function getProductUrl(productName: string, path: string = ''): string {
  const product = PRODUCTS[productName];
  if (!product) {
    throw new Error(`Unknown product: ${productName}`);
  }

  const baseUrl = process.env.BASE_URL || 'https://garfenter.com';

  // Check if we're testing locally
  if (baseUrl.includes('localhost')) {
    return `http://localhost:${product.port}${path}`;
  }

  // Remote subdomain-based URL
  const protocol = product.usesHTTPS ? 'https' : 'https'; // Always HTTPS for production
  const domain = baseUrl.replace(/^https?:\/\//, '');
  return `${protocol}://${product.subdomain}.${domain}${path}`;
}

/**
 * Get product health check URL
 * @param productName - Product key
 * @returns Health check URL
 */
export function getHealthUrl(productName: string): string {
  const product = PRODUCTS[productName];
  if (!product) {
    throw new Error(`Unknown product: ${productName}`);
  }
  return getProductUrl(productName, product.healthEndpoint);
}

/**
 * Get all product names
 * @returns Array of product names
 */
export function getAllProductNames(): string[] {
  return Object.keys(PRODUCTS);
}

/**
 * Get products by database type
 * @param dbType - 'postgresql' or 'mysql'
 * @returns Array of product configs
 */
export function getProductsByDatabase(dbType: 'postgresql' | 'mysql'): ProductConfig[] {
  return Object.values(PRODUCTS).filter(p => p.database === dbType);
}
