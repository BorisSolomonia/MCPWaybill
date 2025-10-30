#!/usr/bin/env node

/**
 * RS.ge Waybill MCP Server
 *
 * Main entry point for the MCP server that connects Claude Desktop to RS.ge Waybill API
 *
 * 🎓 TEACHING: MCP Server Architecture
 * ====================================
 *
 * This server:
 * 1. Loads configuration from config.json
 * 2. Initializes logging and error handling
 * 3. Creates SOAP client for RS.ge API
 * 4. Registers MCP tools that Claude can invoke
 * 5. Listens for tool calls from Claude Desktop via stdio
 *
 * Communication Flow:
 * Claude Desktop ↔ stdio ↔ This MCP Server ↔ SOAP ↔ RS.ge API
 */

import { Server } from '@modelcontextprotocol/sdk/server/index.js';
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import {
  CallToolRequestSchema,
  ListToolsRequestSchema,
} from '@modelcontextprotocol/sdk/types.js';

import { loadConfig, getCredentials, getLoggingConfig, getFeaturesConfig } from './config/config.js';
import { initLogger } from './utils/logger.js';
import { formatErrorForUser } from './utils/error-handler.js';
import { RsWaybillSoapClient } from './services/soap-client.js';

// Import tools
import {
  createServiceAssistantTool,
  executeServiceAssistant,
  type FeatureFlags,
} from './tools/service-assistant.js';

/**
 * Main function - Initialize and start MCP server
 */
async function main() {
  let logger: any;

  try {
    // Load configuration
    const config = loadConfig();

    // Initialize logger
    const loggingConfig = getLoggingConfig(config);
    logger = initLogger(loggingConfig as any);

    logger.info('RS.ge Waybill MCP Server starting', {
      version: config.server.version,
      name: config.server.name,
    });

    // Get credentials
    const credentials = getCredentials(config);
    logger.info('Credentials loaded', {
      user: credentials.user.substring(0, 10) + '...',
    });

    // Get feature flags
    const features = (getFeaturesConfig(config) || {
      getWaybills: true,
      saveWaybill: true,
      sendWaybill: true,
      closeWaybill: true,
      confirmWaybill: true,
      rejectWaybill: true,
      getErrorCodes: true,
      getAkcizCodes: true,
      getNameFromTin: true,
    }) as FeatureFlags;

    const serviceAssistant = createServiceAssistantTool(features);

    // Create SOAP client
    const soapClient = new RsWaybillSoapClient(config.api, credentials);
    logger.info('SOAP client initialized');

    // Verify credentials
    logger.info('Verifying credentials with RS.ge...');
    const authResult = await soapClient.checkServiceUser();
    if (!authResult) {
      throw new Error('Authentication failed. Please check your RS.ge credentials.');
    }
    logger.info('✅ Authentication successful');

    // Create MCP server
    const server = new Server(
      {
        name: config.server.name,
        version: config.server.version,
      },
      {
        capabilities: {
          tools: {},
        },
      }
    );

    /**
     * Handle: List available tools
     */
    server.setRequestHandler(ListToolsRequestSchema, async () => {
      const tools = [serviceAssistant.tool];

      logger.debug('Listed tools', { count: tools.length });
      return { tools };
    });

    /**
     * Handle: Execute tool
     */
    server.setRequestHandler(CallToolRequestSchema, async (request) => {
      const { name, arguments: args } = request.params;

      logger.info('Tool called', { name, args });

      try {
        let result: string;

        switch (name) {
          case 'waybill_service_assistant':
            result = await executeServiceAssistant(soapClient, args, serviceAssistant.metadata);
            break;

          case 'get_waybills':
          case 'lookup_tin':
          case 'get_waybill_types':
          case 'get_error_codes':
          case 'get_akciz_codes':
            result =
              'Please call waybill_service_assistant instead. It will ask the user to pick the job and gather all needed details.';
            break;

          default:
            throw new Error(`Unknown tool: ${name}`);
        }

        logger.info('Tool executed successfully', { name });

        return {
          content: [
            {
              type: 'text',
              text: result,
            },
          ],
        };
      } catch (error) {
        logger.error('Tool execution failed', { name, error });

        return {
          content: [
            {
              type: 'text',
              text: formatErrorForUser(error),
            },
          ],
          isError: true,
        };
      }
    });

    // Connect to stdio transport
    const transport = new StdioServerTransport();
    await server.connect(transport);

    logger.info('✅ MCP server started successfully on stdio');
    const enabledTools = Object.entries(features)
      .filter(([_, v]) => v)
      .map(([k]) => k)
      .join(', ');
    logger.info(`Enabled tools: ${enabledTools}`);

  } catch (error) {
    if (logger) {
      logger.error('Fatal error during startup', { error });
    } else {
      console.error('Fatal error during startup:', error);
    }
    process.exit(1);
  }
}

// Start the server
main().catch((error) => {
  console.error('Unhandled error:', error);
  process.exit(1);
});
