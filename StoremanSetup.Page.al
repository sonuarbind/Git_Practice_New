page 70104 "Storeman Setup"
{
    Caption = 'Storeman Setup';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Administration;
    SourceTable = "Storeman Setup";
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(MasterStatus)
            {
                Caption = 'Master Status Update (Vendor / Customer / Item)';
                field("Status Update Enabled"; Rec."Status Update Enabled")
                {
                    ToolTip = 'Specifies whether vendor, customer and item status changes are sent to Storeman.';
                }
                field("Status Update API URL"; Rec."Status Update API URL")
                {
                    ToolTip = 'Specifies the Storeman webhook URL that receives master status updates.';
                }
            }
            group(PostingResponse)
            {
                Caption = 'Posting Response';
                field("Invoice Response Enabled"; Rec."Invoice Response Enabled")
                {
                    ToolTip = 'Specifies whether posted sales invoice details are sent to Storeman.';
                }
                field("Invoice Response API URL"; Rec."Invoice Response API URL")
                {
                    ToolTip = 'Specifies the Storeman URL that receives posted sales invoice details.';
                }
                field("Cr. Memo Response Enabled"; Rec."Cr. Memo Response Enabled")
                {
                    ToolTip = 'Specifies whether posted sales credit memo details are sent to Storeman.';
                }
                field("Cr. Memo Response API URL"; Rec."Cr. Memo Response API URL")
                {
                    ToolTip = 'Specifies the Storeman URL that receives posted sales credit memo details. Required when sending is on.';
                }
                field("Purch. Inv. Response Enabled"; Rec."Purch. Inv. Response Enabled")
                {
                    ToolTip = 'Specifies whether posted purchase invoice (expense claim) details are sent to Storeman. When on, posting stops if Storeman does not accept them.';
                }
                field("Purch. Inv. Response API URL"; Rec."Purch. Inv. Response API URL")
                {
                    ToolTip = 'Specifies the Storeman URL that receives posted purchase invoice details. Required when sending is on.';
                }
                field("Purch. Cr. Memo Response Enabled"; Rec."Purch. Cr. Memo Response Enabled")
                {
                    ToolTip = 'Specifies whether posted purchase credit memo details are sent to Storeman. When on, posting stops if Storeman does not accept them.';
                }
                field("Purch. Cr. Memo Response API URL"; Rec."Purch. Cr. Memo Response API URL")
                {
                    ToolTip = 'Specifies the Storeman URL that receives posted purchase credit memo details. Required when sending is on.';
                }
            }

            group(VendorLedger)
            {
                Caption = 'Vendor Ledger Report';
                field("Vendor Ledger Enabled"; Rec."Vendor Ledger Enabled")
                {
                    ToolTip = 'Specifies whether the Vendor Ledger Report can be sent to Storeman.';
                }
                field("Vendor Ledger API URL"; Rec."Vendor Ledger API URL")
                {
                    ToolTip = 'Specifies the Storeman URL that receives the Vendor Ledger Report. Required when sending is on.';
                }
            }

            group(Connection)
            {
                Caption = 'Connection';
                field("API Key Header Name"; Rec."API Key Header Name")
                {
                    ToolTip = 'Specifies the HTTP header used to send the API key to Storeman, for example x-api-key. Leave blank if Storeman needs no key.';
                }
                field(ApiKey; ApiKeyText)
                {
                    Caption = 'API Key';
                    ExtendedDatatype = Masked;
                    ToolTip = 'Specifies the API key sent to Storeman. It is stored in isolated storage, not in the table.';

                    trigger OnValidate()
                    begin
                        Rec.SetApiKey(ApiKeyText);
                        UpdateApiKeyText();
                    end;
                }
                field("Request Timeout (Sec.)"; Rec."Request Timeout (Sec.)")
                {
                    ToolTip = 'Specifies how long BC waits for Storeman to answer.';
                }
                field("Show API Messages"; Rec."Show API Messages")
                {
                    ToolTip = 'Specifies whether users see a message with the Storeman API result. Failures are always shown and logged.';
                }
            }

            group(AzureStorage)
            {
                Caption = 'Azure Blob Storage (Vendor Attachments)';
                field("Azure Storage Account"; Rec."Azure Storage Account")
                {
                    ToolTip = 'Specifies the Azure storage account name that holds the vendor attachments.';
                }
                field("Azure Container Name"; Rec."Azure Container Name")
                {
                    ToolTip = 'Specifies the blob container that holds the vendor attachments.';
                }
                field(AzureKey; AzureKeyText)
                {
                    Caption = 'Azure Access Key';
                    ExtendedDatatype = Masked;
                    ToolTip = 'Specifies the storage account access key. It is stored in isolated storage, not in the table.';

                    trigger OnValidate()
                    begin
                        Rec.SetAzureKey(AzureKeyText);
                        UpdateAzureKeyText();
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            // TEMPORARY - for testing only. Remove before go-live.
            action(DeleteStagingData)
            {
                Caption = 'Delete Storeman Staging Data (Testing)';
                Image = Delete;
                ToolTip = 'Deletes all Storeman API staging rows and JV batches so testing can start with fresh data. Excel-upload rows, sales documents and logs are not touched.';

                trigger OnAction()
                begin
                    DeleteStoremanStagingData();
                end;
            }
        }
        area(Navigation)
        {
            action(IntegrationLogs)
            {
                Caption = 'Integration Logs';
                Image = Log;
                RunObject = page "Storeman Integration Logs";
                ToolTip = 'Shows the Storeman integration log.';
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.GetSetup();
        UpdateApiKeyText();
        UpdateAzureKeyText();
    end;

    // TEMPORARY - for testing only. Remove together with the DeleteStagingData action.
    local procedure DeleteStoremanStagingData()
    var
        RawJV: Record "Raw JV Data";
        RawJVProcessed: Record "Raw JV Data";
        RawJVBatchHeader: Record "Raw JV Batch Header";
        ApiRowCount: Integer;
        ProcessedRowCount: Integer;
        BatchCount: Integer;
    begin
        // Only Storeman API rows. Excel-upload rows share this table and must stay.
        RawJV.SetRange("Received via API", true);
        ApiRowCount := RawJV.Count();
        // API rows created before "Received via API" existed are recognised by their sales line link.
        RawJVProcessed.SetRange("Received via API", false);
        RawJVProcessed.SetRange("Sales Line Created", true);
        ProcessedRowCount := RawJVProcessed.Count();
        BatchCount := RawJVBatchHeader.Count();

        if ApiRowCount + ProcessedRowCount + BatchCount = 0 then begin
            Message(NothingToDeleteMsg);
            exit;
        end;

        if not Confirm(DeleteStagingQst, false, ApiRowCount + ProcessedRowCount, BatchCount, CompanyName()) then
            exit;

        RawJV.DeleteAll();
        RawJVProcessed.DeleteAll();
        RawJVBatchHeader.DeleteAll();
        Message(StagingDeletedMsg, ApiRowCount + ProcessedRowCount, BatchCount);
    end;

    local procedure UpdateApiKeyText()
    begin
        // Never show the stored key; show a placeholder when one exists.
        if Rec.HasApiKey() then
            ApiKeyText := '********'
        else
            ApiKeyText := '';
    end;

    local procedure UpdateAzureKeyText()
    begin
        if Rec.HasAzureKey() then
            AzureKeyText := '********'
        else
            AzureKeyText := '';
    end;

    var
        ApiKeyText: Text;
        AzureKeyText: Text;
        DeleteStagingQst: Label 'This deletes %1 Storeman staging row(s) and %2 JV batch(es) in company %3.\Excel-upload rows, sales documents and integration logs are not deleted.\\Do you want to continue?', Comment = '%1 = Staging rows, %2 = Batches, %3 = Company';
        StagingDeletedMsg: Label '%1 staging row(s) and %2 JV batch(es) deleted.', Comment = '%1 = Staging rows, %2 = Batches';
        NothingToDeleteMsg: Label 'There is no Storeman staging data to delete.';
}
