/**
 * MCP Tool: Get Waybills
 *
 * Allows Claude to query waybills by date range
 */

import { z } from 'zod';
import type { RsWaybillSoapClient } from '../services/soap-client.js';
import { getLogger } from '../utils/logger.js';
import { formatErrorForUser } from '../utils/error-handler.js';
import { analyzeWaybills, formatAnalytics, formatWaybillDetails } from '../utils/waybill-analytics.js';

/**
 * Input schema for get_waybills tool
 */
export const GetWaybillsInputSchema = z.object({
  start_date: z.string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, 'Date must be in YYYY-MM-DD format')
    .describe('Start date in YYYY-MM-DD format (e.g., "2025-10-17")'),
  end_date: z.string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, 'Date must be in YYYY-MM-DD format')
    .describe('End date in YYYY-MM-DD format (e.g., "2025-10-20")'),
  buyer_tin: z.string()
    .optional()
    .describe('Optional: Filter by buyer TIN (tax identification number)'),
  include_details: z.boolean()
    .optional()
    .default(false)
    .describe('Optional: Include detailed waybill list (default: false, returns only analytics)'),
  detail_limit: z.number()
    .optional()
    .default(10)
    .describe('Optional: Maximum number of detailed waybills to show (default: 10)'),
});

export type GetWaybillsInput = z.infer<typeof GetWaybillsInputSchema>;

/**
 * Tool definition for MCP server
 */
export const getWaybillsTool = {
  name: 'get_waybills',
  description:
    'Get waybills from RS.ge for a specific date range with comprehensive analytics. ' +
    'Returns pre-calculated summaries including: totals, status breakdown, type breakdown, ' +
    'top buyers, driver statistics, vehicle statistics, and daily breakdown. ' +
    'Optionally includes detailed waybill list. This saves Claude from having to calculate analytics.',
  inputSchema: {
    type: 'object' as const,
    properties: {
      start_date: {
        type: 'string',
        description: 'Start date in YYYY-MM-DD format (e.g., "2025-10-17")',
        pattern: '^\\d{4}-\\d{2}-\\d{2}$',
      },
      end_date: {
        type: 'string',
        description: 'End date in YYYY-MM-DD format (e.g., "2025-10-20")',
        pattern: '^\\d{4}-\\d{2}-\\d{2}$',
      },
      buyer_tin: {
        type: 'string',
        description: 'Optional: Filter by buyer TIN (tax identification number)',
      },
      include_details: {
        type: 'boolean',
        description: 'Optional: Include detailed waybill list (default: false, returns only analytics)',
        default: false,
      },
      detail_limit: {
        type: 'number',
        description: 'Optional: Maximum number of detailed waybills to show (default: 10)',
        default: 10,
      },
    },
    required: ['start_date', 'end_date'],
  },
};

/**
 * Execute get_waybills tool
 */
export async function executeGetWaybills(
  client: RsWaybillSoapClient,
  input: unknown
): Promise<string> {
  const logger = getLogger();

  try {
    // Validate input
    const validated = GetWaybillsInputSchema.parse(input);

    logger.info('Getting waybills', {
      startDate: validated.start_date,
      endDate: validated.end_date,
      buyerTin: validated.buyer_tin,
    });

    // Call SOAP API
    const waybills = await client.getWaybillsV1(
      validated.start_date,
      validated.end_date,
      validated.buyer_tin
    );

    logger.info(`Retrieved ${waybills.length} waybills`);

    // Handle empty results
    if (waybills.length === 0) {
      return `No waybills found for date range ${validated.start_date} to ${validated.end_date}` +
        (validated.buyer_tin ? ` with buyer TIN ${validated.buyer_tin}` : '');
    }

    // Generate analytics
    const analytics = analyzeWaybills(waybills, validated.start_date, validated.end_date);
    const analyticsText = formatAnalytics(analytics);

    // Build response
    let response = analyticsText;

    // Optionally include detailed waybill list
    if (validated.include_details) {
      const detailsText = formatWaybillDetails(waybills, validated.detail_limit || 10);
      response += '\n' + detailsText;
    } else {
      response += '\n\n💡 Tip: Use include_details=true to see individual waybill details';
    }

    return response;

  } catch (error) {
    logger.error('Error in get_waybills tool', { error });
    return formatErrorForUser(error);
  }
}
