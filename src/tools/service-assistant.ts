/**
 * Conversational Service Assistant Tool
 *
 * Guides Claude through a kid-friendly dialog to choose the correct SOAP service
 * and collects all required input before executing the underlying operation.
 */

import { z } from 'zod';
import type { RsWaybillSoapClient } from '../services/soap-client.js';
import { getLogger } from '../utils/logger.js';
import { formatErrorForUser } from '../utils/error-handler.js';
import { executeGetWaybills } from './get-waybills.js';
import { executeLookupTin } from './lookup-tin.js';
import {
  executeGetAkcizCodes,
  executeGetErrorCodes,
  executeGetWaybillTypes,
} from './get-dictionaries.js';

export type FeatureFlags = {
  getWaybills: boolean;
  saveWaybill: boolean;
  sendWaybill: boolean;
  closeWaybill: boolean;
  confirmWaybill: boolean;
  rejectWaybill: boolean;
  getErrorCodes: boolean;
  getAkcizCodes: boolean;
  getNameFromTin: boolean;
};

const ServiceId = z.enum([
  'show_waybills',
  'lookup_company',
  'send_waybill',
  'close_waybill',
  'confirm_waybill',
  'reject_waybill',
  'list_error_codes',
  'list_waybill_types',
  'search_excise_codes',
]);

export type ServiceIdType = z.infer<typeof ServiceId>;

const ServiceAssistantInputSchema = z
  .object({
    service: ServiceId.optional(),
    start_date: z.string().optional(),
    end_date: z.string().optional(),
    buyer_tin: z.string().optional(),
    include_details: z.union([z.boolean(), z.string()]).optional(),
    detail_limit: z.union([z.number(), z.string()]).optional(),
    tin: z.string().optional(),
    waybill_id: z.string().optional(),
    search_text: z.string().optional(),
  })
  .passthrough();

export type ServiceAssistantInput = z.infer<typeof ServiceAssistantInputSchema>;

type ServiceDefinition = {
  id: ServiceIdType;
  title: string;
  description: string;
  requiredFields: Array<{
    key: keyof ServiceAssistantInput;
    question: string;
  }>;
};

const BASE_SERVICE_DEFINITIONS: ServiceDefinition[] = [
  {
    id: 'show_waybills',
    title: 'Show my waybills for some days',
    description: 'Needs a start day and an end day written like 2025-10-21.',
    requiredFields: [
      {
        key: 'start_date',
        question: 'What day do we start from? Please say it like 2025-10-21.',
      },
      {
        key: 'end_date',
        question: 'What is the last day? Please say it like 2025-10-23.',
      },
    ],
  },
  {
    id: 'lookup_company',
    title: 'Find a company name using its tax number',
    description: 'Needs the 9 to 11 digit tax number.',
    requiredFields: [
      {
        key: 'tin',
        question: 'Please tell me the tax number (9 to 11 digits).',
      },
    ],
  },
  {
    id: 'send_waybill',
    title: 'Send a waybill to RS.ge',
    description: 'Needs the waybill ID you want to send.',
    requiredFields: [
      {
        key: 'waybill_id',
        question: 'What is the waybill ID number?',
      },
    ],
  },
  {
    id: 'close_waybill',
    title: 'Close a waybill after delivery',
    description: 'Needs the waybill ID you want to close.',
    requiredFields: [
      {
        key: 'waybill_id',
        question: 'What is the waybill ID number?',
      },
    ],
  },
  {
    id: 'confirm_waybill',
    title: 'Confirm that the goods arrived',
    description: 'Needs the waybill ID you want to confirm.',
    requiredFields: [
      {
        key: 'waybill_id',
        question: 'What is the waybill ID number?',
      },
    ],
  },
  {
    id: 'reject_waybill',
    title: 'Reject a waybill',
    description: 'Needs the waybill ID you want to reject.',
    requiredFields: [
      {
        key: 'waybill_id',
        question: 'What is the waybill ID number?',
      },
    ],
  },
  {
    id: 'list_error_codes',
    title: 'Show RS.ge error explanations',
    description: 'No extra details needed.',
    requiredFields: [],
  },
  {
    id: 'list_waybill_types',
    title: 'Show all waybill types',
    description: 'No extra details needed.',
    requiredFields: [],
  },
  {
    id: 'search_excise_codes',
    title: 'Search excise (akciz) codes',
    description: 'Needs the word you want to search for.',
    requiredFields: [
      {
        key: 'search_text',
        question: 'What word should I look for in the excise codes?',
      },
    ],
  },
];

function filterServicesByFeatures(features: FeatureFlags): ServiceDefinition[] {
  return BASE_SERVICE_DEFINITIONS.filter((service) => {
    switch (service.id) {
      case 'show_waybills':
        return features.getWaybills;
      case 'lookup_company':
        return features.getNameFromTin;
      case 'send_waybill':
        return features.sendWaybill;
      case 'close_waybill':
        return features.closeWaybill;
      case 'confirm_waybill':
        return features.confirmWaybill;
      case 'reject_waybill':
        return features.rejectWaybill;
      case 'list_error_codes':
        return features.getErrorCodes;
      case 'search_excise_codes':
        return features.getAkcizCodes;
      case 'list_waybill_types':
        return true;
      default:
        return false;
    }
  });
}

function buildFriendlyMenu(services: ServiceDefinition[]): string {
  const header =
    'Hi there! I am your RS helper bot. Which job do you want me to do?\n' +
    'Please pick one of these. Just repeat the sentence that fits best:';

  const lines = services.map((service) => `- ${service.title}`);

  return `${header}\n${lines.join('\n')}`;
}

function buildMissingFieldPrompt(service: ServiceDefinition, missing: Array<keyof ServiceAssistantInput>): string {
  if (missing.length === 0) {
    return '';
  }

  const questions = service.requiredFields
    .filter((field) => missing.includes(field.key))
    .map((field) => `- ${field.question}`);

  return [
    `To ${service.title.toLowerCase()} I still need a bit more info:`,
    ...questions,
    'Please tell me the answers in plain words.',
  ].join('\n');
}

function parseBoolean(value: unknown): boolean | undefined {
  if (typeof value === 'boolean') {
    return value;
  }
  if (typeof value === 'string') {
    const trimmed = value.trim().toLowerCase();
    if (trimmed === 'true' || trimmed === 'yes' || trimmed === 'y') {
      return true;
    }
    if (trimmed === 'false' || trimmed === 'no' || trimmed === 'n') {
      return false;
    }
  }
  return undefined;
}

function parseNumber(value: unknown): number | undefined {
  if (typeof value === 'number' && !Number.isNaN(value)) {
    return value;
  }
  if (typeof value === 'string' && value.trim() !== '') {
    const parsed = Number(value.trim());
    if (!Number.isNaN(parsed)) {
      return parsed;
    }
  }
  return undefined;
}

export function createServiceAssistantTool(features: FeatureFlags) {
  const services = filterServicesByFeatures(features);

  return {
    tool: {
      name: 'waybill_service_assistant',
      description:
        'Guides the user through a friendly chat to pick an RS.ge waybill service and collects every detail before running it.',
      inputSchema: {
        type: 'object' as const,
        properties: {
          service: {
            type: 'string',
            enum: services.map((service) => service.id),
            description: 'Which job to run. Must match one of the friendly menu options.',
          },
          start_date: {
            type: 'string',
            description: 'For show_waybills: start date in YYYY-MM-DD.',
            pattern: '^\\d{4}-\\d{2}-\\d{2}$',
          },
          end_date: {
            type: 'string',
            description: 'For show_waybills: end date in YYYY-MM-DD.',
            pattern: '^\\d{4}-\\d{2}-\\d{2}$',
          },
          buyer_tin: {
            type: 'string',
            description: 'Optional filter for show_waybills.',
          },
          include_details: {
            type: 'boolean',
            description: 'For show_waybills: true to list each waybill.',
          },
          detail_limit: {
            type: 'number',
            description: 'For show_waybills: how many detailed entries to show.',
          },
          tin: {
            type: 'string',
            description: 'For lookup_company: TIN number.',
          },
          waybill_id: {
            type: 'string',
            description: 'For send/close/confirm/reject: waybill ID.',
          },
          search_text: {
            type: 'string',
            description: 'For search_excise_codes: text to search.',
          },
        },
        required: [],
      },
    },
    metadata: {
      menu: buildFriendlyMenu(services),
      services,
    },
  };
}

export async function executeServiceAssistant(
  client: RsWaybillSoapClient,
  rawInput: unknown,
  metadata: ReturnType<typeof createServiceAssistantTool>['metadata']
): Promise<string> {
  const logger = getLogger();

  try {
    const input = ServiceAssistantInputSchema.parse(rawInput || {});
    const services = metadata.services as ServiceDefinition[];

    if (!input.service) {
      logger.info('Service assistant: prompting for service choice');
      return metadata.menu;
    }

    const selected = services.find((service) => service.id === input.service);
    if (!selected) {
      return 'That job is not available right now. Please pick one from the list I showed you.';
    }

    const missingFields = selected.requiredFields
      .map((field) => field.key)
      .filter((key) => {
        const value = input[key];
        return value === undefined || value === null || value === '';
      });

    if (missingFields.length > 0) {
      logger.info('Service assistant: waiting for more details', {
        service: selected.id,
        missingFields,
      });
      return buildMissingFieldPrompt(selected, missingFields);
    }

    logger.info('Service assistant: executing service', { service: selected.id });
    switch (selected.id) {
      case 'show_waybills': {
        const includeDetails = parseBoolean(input.include_details);
        const detailLimit = parseNumber(input.detail_limit);
        return executeGetWaybills(client, {
          start_date: input.start_date,
          end_date: input.end_date,
          buyer_tin: input.buyer_tin,
          include_details: includeDetails === undefined ? undefined : includeDetails,
          detail_limit: detailLimit === undefined ? undefined : detailLimit,
        });
      }

      case 'lookup_company':
        return executeLookupTin(client, { tin: input.tin });

      case 'send_waybill': {
        const result = await client.sendWaybill(String(input.waybill_id));
        return `Waybill ${input.waybill_id} has been sent. Server response: ${result}`;
      }

      case 'close_waybill': {
        const result = await client.closeWaybill(String(input.waybill_id));
        return `Waybill ${input.waybill_id} is now closed. Server response: ${result}`;
      }

      case 'confirm_waybill': {
        const result = await client.confirmWaybill(String(input.waybill_id));
        return `Waybill ${input.waybill_id} is confirmed. Server response: ${result}`;
      }

      case 'reject_waybill': {
        const result = await client.rejectWaybill(String(input.waybill_id));
        return `Waybill ${input.waybill_id} is rejected. Server response: ${result}`;
      }

      case 'list_error_codes':
        return executeGetErrorCodes(client);

      case 'list_waybill_types':
        return executeGetWaybillTypes(client);

      case 'search_excise_codes':
        return executeGetAkcizCodes(client, { search: input.search_text });

      default:
        return 'I know how to ask about that job, but I do not know how to run it yet.';
    }
  } catch (error) {
    logger.error('Service assistant failed', { error });
    return formatErrorForUser(error);
  }
}
