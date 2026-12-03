page 60009 "Storeman Vendor API"
{
    ApplicationArea = All;
    Caption = 'storemanVendorAPI';
    DelayedInsert = true;
    ModifyAllowed = true;
    Editable = true;
    PageType = API;
    APIPublisher = 'storeman';
    APIGroup = 'vendor';
    APIVersion = 'v2.0';
    EntityName = 'storemanVendor';
    EntitySetName = 'storemanVendors';
    SourceTable = Vendor;
    ODataKeyFields = SystemId;
Arbind kumar
Hi how are?


    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field(systemId; Rec.SystemId)
                {
                    Caption = 'SystemId';
                }
                field(no; Rec."No.")
                {
                    Caption = 'No.';
                    Editable = false;
                }
                field(name; Rec.Name)
                {
                    Caption = 'Name';
                }
                field(address; Rec.Address)
                {
                    Caption = 'Address';
                }
                field(address2; Rec."Address 2")
                {
                    Caption = 'Address 2';
                }
                field(city; Rec.City)
                {
                    Caption = 'City';
                }
                field(postCode; Rec."Post Code")
                {
                    Caption = 'Post Code';
                }
                field(stateCode; Rec."State Code")
                {
                    Caption = 'State Code';
                }
                field(countryRegionCode; Rec."Country/Region Code")
                {
                    Caption = 'Country/Region Code';
                }
                field(mobilePhoneNo; Rec."Mobile Phone No.")
                {
                    Caption = 'Mobile Phone No.';
                }
                field(contact; Rec.Contact)
                {
                    Caption = 'Contact';
                }
                field(phoneNo; Rec."Phone No.")
                {
                    Caption = 'Phone No.';
                }
                field(eMail; Rec."E-Mail")
                {
                    Caption = 'Email';
                }
                field(paymentTermsCode; Rec."Payment Terms Code")
                {
                    Caption = 'Payment Terms Code';
                }
                field(purchaserCode; Rec."Purchaser Code")
                {
                    Caption = 'Purchaser Code';
                }
                field(pANNo; Rec."P.A.N. No.")
                {
                    Caption = 'P.A.N. No.';
                }
                field(gstRegistrationNo; Rec."GST Registration No.")
                {
                    Caption = 'GST Registration No.';
                }
                field(aRNNo; Rec."ARN No.")
                {
                    Caption = 'ARN No.';
                }
                field(gstVendorType; Rec."GST Vendor Type")
                {
                    Caption = 'GST Vendor Type';
                }
                field(assesseeCode; Rec."Assessee Code")
                {
                    Caption = 'Assessee Code';
                }
                field(genBusPostingGroup; Rec."Gen. Bus. Posting Group")
                {
                    Caption = 'Gen. Bus. Posting Group';
                }
                field(vendorType; Rec."Vendor Type")
                {
                    Caption = 'Vendor Type';
                }
                field(blocked; Rec.Blocked)
                {
                    Caption = 'Blocked';
                }
                field(vendorPostingGroup; Rec."Vendor Posting Group")
                {
                    Caption = 'Vendor Posting Group';
                }
                field(vendorCategory; Rec."Vendor Category")
                {
                    Caption = 'Vendor Category';
                }
                field(msmeRegistrationNo; Rec."MSME Registration No.")
                {
                    Caption = 'MSME Registration No.';
                }
                field(msmeRegApplicable; Rec."MSME Reg. Applicable")
                {
                    Caption = 'MSME Reg. Applicable';
                }
                field(preferredBankAccountCode; Rec."Preferred Bank Account Code")
                {
                    Caption = 'Preferred Bank Account Code';
                }
                field(bankNameTemp; Rec."Bank Name Temp")
                {
                    Caption = 'Bank Name';
                }
                field(bankAddressTemp; Rec."Bank Address Temp")
                {
                    Caption = 'Bank Address';
                }
                field(bankAccountNoTemp; Rec."Bank Account No Temp")
                {
                    Caption = 'Bank Account No.';
                }
                field(iFSCCode; Rec."Bank Branch Temp")
                {
                    Caption = 'IFSC Code';
                }
                field(sWIFTCodeTemp; Rec."SWIFT Code Temp")
                {
                    Caption = 'SWIFT Code';
                }
                field(tDSSectionTemp; Rec."TDS Section Temp")
                {
                    Caption = 'TDS Section Temp';
                }
                // Azure attachments: the files are already in Azure Blob Storage with names starting
                // "<attachmentId>-". They are linked to the vendor automatically after it is saved.
                field(attachmentId; Rec."Attachment ID")
                {
                    Caption = 'Attachment ID';
                }
                field(createdByStoreman; Rec."Created by Storeman")
                {
                    Caption = 'Created by Storeman';
                    Editable = false;
                }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        StoremanAPIContext: Codeunit "Storeman API Context";
    begin
        StoremanAPIContext.SetStoremanApiCall();
        Rec."Created by Storeman" := true;
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        // Safety net in case the item is inserted through this page trigger.
        Rec."Created by Storeman" := true;
        exit(true);
    end;

    trigger OnOpenPage()
    var
        StoremanProcessSetup: Codeunit "Storeman Process Setup";
        StoremanAPIContext: Codeunit "Storeman API Context";
    begin
        StoremanProcessSetup.CheckEnabled();
        StoremanAPIContext.SetStoremanApiCall();
    end;

}
