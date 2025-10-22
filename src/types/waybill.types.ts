/**
 * TypeScript Type Definitions for RS.ge Waybill API
 *
 * These types match the SOAP API XML structure
 * Based on Postman collection analysis
 */

/**
 * Waybill goods/item
 */
export interface WaybillGoods {
  ID: string;                  // Item ID (normalized to string)
  W_NAME: string;              // Item name
  UNIT_ID: string;             // Unit of measurement ID (normalized to string)
  UNIT_TXT?: string;           // Unit of measurement text
  QUANTITY: number;            // Quantity
  PRICE: number;               // Unit price
  STATUS?: number;             // Status
  AMOUNT: number;              // Total amount (QUANTITY * PRICE)
  BAR_CODE?: string;           // Barcode
  A_ID?: string;               // Akciz ID (normalized to string)
  VAT_TYPE?: number;           // VAT type
}

/**
 * Main waybill structure
 */
export interface Waybill {
  ID: string;                           // Waybill ID (normalized to string)
  TYPE: number;                         // Waybill type (2=sale, 6=sub-waybill, etc.)
  BUYER_TIN: string;                    // Buyer tax identification number
  CHEK_BUYER_TIN?: number;              // Check buyer TIN flag
  BUYER_NAME: string;                   // Buyer name
  SELLER_TIN?: string;                  // Seller TIN
  SELLER_UN_ID?: string;                // Seller unit ID (normalized to string)
  START_ADDRESS?: string;               // Start address
  END_ADDRESS: string;                  // End/delivery address
  DRIVER_TIN?: string;                  // Driver TIN
  CHEK_DRIVER_TIN?: number;             // Check driver TIN flag
  DRIVER_NAME?: string;                 // Driver name
  TRANSPORT_COAST?: number;             // Transportation cost
  TRANSPORTER_TIN?: string;             // Transporter TIN (for type 8)
  RECEPTION_INFO?: string;              // Reception info
  RECEIVER_INFO?: string;               // Receiver info
  DELIVERY_DATE?: string;               // Delivery date (ISO format)
  STATUS: number;                       // Status (0=draft, 1=sent, 2=closed, 8=transporter)
  PAR_ID?: string;                      // Parent waybill ID (normalized to string)
  FULL_AMOUNT: number;                  // Total amount
  CAR_NUMBER?: string;                  // Car number/license plate
  WAYBILL_NUMBER?: string;              // Waybill number
  S_USER_ID?: string;                   // Service user ID (normalized to string)
  BEGIN_DATE: string;                   // Begin date (ISO format)
  CREATE_DATE?: string;                 // Create date (ISO format)
  TRAN_COST_PAYER?: number;             // Transport cost payer
  TRANS_ID: number;                     // Transportation type ID
  TRANS_TXT?: string;                   // Transportation type text
  COMMENT?: string;                     // Comment
  CATEGORY?: string;                    // Category
  GOODS_LIST?: {
    GOODS: WaybillGoods | WaybillGoods[];  // Can be single object or array
  };
  SUB_WAYBILLS?: any;                   // Sub-waybills (if TYPE=6)
}

/**
 * Response from get_waybills or get_waybills_v1
 */
export interface GetWaybillsResponse {
  WAYBILL_LIST?: {
    WAYBILL?: Waybill | Waybill[];      // Can be single object or array
  };
}

/**
 * Response from get_waybill (single waybill)
 */
export interface GetWaybillResponse {
  WAYBILL?: Waybill;
}

/**
 * Response from save_waybill
 */
export interface SaveWaybillResponse {
  SAVE_WAYBILL_RESULT?: string;  // Returns waybill ID (normalized to string)
}

/**
 * Response from send_waybill
 */
export interface SendWaybillResponse {
  SEND_WAYBILL_RESULT?: string;
}

/**
 * Response from close_waybill
 */
export interface CloseWaybillResponse {
  CLOSE_WAYBILL_RESULT?: string;
}

/**
 * Response from confirm_waybill
 */
export interface ConfirmWaybillResponse {
  CONFIRM_WAYBILL_RESULT?: string;
}

/**
 * Response from reject_waybill
 */
export interface RejectWaybillResponse {
  REJECT_WAYBILL_RESULT?: string;
}

/**
 * Error code entry
 */
export interface ErrorCode {
  CODE: string;  // Normalized to string
  NAME: string;
  DESCRIPTION?: string;
}

/**
 * Response from get_error_codes
 */
export interface GetErrorCodesResponse {
  ERROR_CODES?: {
    ERROR_CODE: ErrorCode | ErrorCode[];
  };
}

/**
 * Akciz code entry
 */
export interface AkcizCode {
  CODE: string;  // Normalized to string
  NAME: string;
  DESCRIPTION?: string;
}

/**
 * Response from get_akciz_codes
 */
export interface GetAkcizCodesResponse {
  AKCIZ_CODES?: {
    AKCIZ: AkcizCode | AkcizCode[];
  };
}

/**
 * Waybill type entry
 */
export interface WaybillType {
  TYPE_ID: number;
  TYPE_NAME: string;
}

/**
 * Response from get_waybill_types
 */
export interface GetWaybillTypesResponse {
  WAYBILL_TYPES?: {
    TYPE: WaybillType | WaybillType[];
  };
}

/**
 * Response from get_name_from_tin
 */
export interface GetNameFromTinResponse {
  NAME?: string;
}

/**
 * Service user entry
 */
export interface ServiceUser {
  USER_ID: string;  // Normalized to string
  USER_NAME: string;
  TIN: string;
}

/**
 * Response from get_service_users
 */
export interface GetServiceUsersResponse {
  USERS?: {
    USER: ServiceUser | ServiceUser[];
  };
}

/**
 * Helper type to normalize single object or array
 * Ensures we always work with arrays internally
 */
export type ArrayOrSingle<T> = T | T[];

/**
 * Normalize array response
 * If XML has single element, parser returns object not array
 * This function always returns an array
 */
export function normalizeToArray<T>(value: ArrayOrSingle<T> | undefined): T[] {
  if (!value) return [];
  return Array.isArray(value) ? value : [value];
}

/**
 * Normalize ID to string
 * Converts string | number to string consistently
 */
export function normalizeId(id: string | number | undefined): string | undefined {
  if (id === undefined || id === null) return undefined;
  return String(id);
}

/**
 * Normalize waybill IDs from API response
 * Ensures all ID fields are strings
 */
export function normalizeWaybill(waybill: any): Waybill {
  return {
    ...waybill,
    ID: String(waybill.ID),
    SELLER_UN_ID: normalizeId(waybill.SELLER_UN_ID),
    PAR_ID: normalizeId(waybill.PAR_ID),
    S_USER_ID: normalizeId(waybill.S_USER_ID),
    GOODS_LIST: waybill.GOODS_LIST ? {
      GOODS: normalizeToArray(waybill.GOODS_LIST.GOODS).map((g: any) => ({
        ...g,
        ID: String(g.ID),
        UNIT_ID: String(g.UNIT_ID),
        A_ID: normalizeId(g.A_ID),
      }))
    } : undefined,
  };
}
