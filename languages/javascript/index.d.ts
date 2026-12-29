export type Json = null | boolean | number | string | Json[] | { [key: string]: Json };

export class NetworkError extends Error {}

/** Uses the current CLI session. Run `ipto-network login` separately. */
export class Client {
  me(): Promise<Json>;
  profile(): Promise<Json>;
  listings(): Promise<Json>;
  requests(): Promise<Json>;
  request(id: string): Promise<Json>;
  responses(): Promise<Json>;
  drives(): Promise<Json>;
  offers(): Promise<Json>;
  orders(): Promise<Json>;
  /** Preview metadata locally; set confirm to true to save a private draft. */
  draft(file: string, confirm?: boolean): Promise<Json>;
  /** Use the updated_at value from listings(). Defaults to preview. */
  submit(id: string, updatedAt: string, confirm?: boolean): Promise<Json>;
  /** Preview a response locally; set confirm to true to send it. */
  respond(id: string, file: string, confirm?: boolean): Promise<Json>;
  /** Revoke the CLI session and clear its stored credential. */
  logout(): Promise<Json>;
}
