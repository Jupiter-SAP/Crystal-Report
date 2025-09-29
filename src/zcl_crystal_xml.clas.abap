CLASS zcl_crystal_xml DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
  CLASS-DATA : access_token TYPE string .
    CLASS-DATA : xml_file TYPE string .
    TYPES :
      BEGIN OF struct,
        xdp_template TYPE string,
        xml_data     TYPE string,
        form_type    TYPE string,
        form_locale  TYPE string,
        tagged_pdf   TYPE string,
        embed_font   TYPE string,
      END OF struct."


  CLASS-METHODS:
   create_client
        IMPORTING url           TYPE string
        RETURNING VALUE(result) TYPE REF TO if_web_http_client
        RAISING   cx_static_check ,

  read_posts
  IMPORTING companycode TYPE string
            document    TYPE string
            fiscalyear  TYPE string
  RETURNING VALUE(result12)  TYPE string ##NEEDED

  RAISING   cx_static_check .

  PROTECTED SECTION.
  PRIVATE SECTION.
    CONSTANTS lc_ads_render TYPE string VALUE '/ads.restapi/v1/adsRender/pdf'.
    CONSTANTS  lv1_url    TYPE string VALUE 'https://adsrestapi-formsprocessing.cfapps.jp10.hana.ondemand.com/v1/adsRender/pdf?templateSource=storageName&TraceLevel=2'  .
    CONSTANTS  lv2_url    TYPE string VALUE 'https://dev-tcul4uw9.authentication.jp10.hana.ondemand.com/oauth/token'  .
    CONSTANTS lc_storage_name TYPE string VALUE 'templateSource=storageName'.
    CONSTANTS lc_template_name TYPE string VALUE 'zcrystal_report/zcrystal_report'.

ENDCLASS.

CLASS zcl_crystal_xml IMPLEMENTATION.

  METHOD create_client .
    DATA(dest) = cl_http_destination_provider=>create_by_url( url ).
    result = cl_web_http_client_manager=>create_by_http_destination( dest ).
  ENDMETHOD .

METHOD read_posts.

  DATA lt_document_input TYPE STANDARD TABLE OF string.
  DATA: lt_document_range TYPE RANGE OF string,
        lt_supplier_range TYPE RANGE OF string,
        lv_supplier       TYPE string.

  IF document IS NOT INITIAL.
    SPLIT document AT ',' INTO TABLE lt_document_input.
  ENDIF.

  LOOP AT lt_document_input INTO DATA(lv_temp).
    CONDENSE lv_temp NO-GAPS.
    lv_supplier = lv_temp.

    APPEND VALUE #( sign = 'I'
                    option = 'EQ'
                    low = lv_supplier ) TO lt_document_range.
  ENDLOOP.

  SELECT FROM i_operationalacctgdocitem
    FIELDS  supplier
    WHERE accountingdocument IN @lt_document_range
    AND supplier IS NOT INITIAL
    GROUP BY supplier
    INTO TABLE @DATA(lt_check).

    LOOP AT lt_check INTO DATA(lv_check).
    CONDENSE lv_check NO-GAPS.
    lv_supplier = lv_check.

    APPEND VALUE #( sign = 'I'
                    option = 'EQ'
                    low = lv_supplier ) TO lt_supplier_range.
  ENDLOOP.


  SELECT FROM i_operationalacctgdocitem AS a
  FIELDS  a~supplier , a~AmountInCompanyCodeCurrency , a~BusinessPlace
  , a~CompanyCode , a~FiscalYear
  WHERE a~supplier IN @lt_supplier_range AND a~companycode = @companycode
        AND a~FiscalYear = @fiscalyear
        AND a~businessplace <> ''
        AND a~financialaccounttype = 'K' AND a~ClearingJournalEntry = ''
  INTO TABLE @DATA(it_amount).

  SELECT FROM i_operationalacctgdocitem AS a
  INNER JOIN i_supplier AS b ON a~supplier = b~supplier
  FIELDS  a~supplier , b~suppliername , a~accountingdocument , a~amountincompanycodecurrency,
          a~paymentreference , a~documentdate ,a~netduedate , a~withholdingtaxamount , a~companycode,
          a~FiscalYear,
          a~businessplace , a~postingdate , a~accountingdocumenttype , a~companycodecurrency
  WHERE a~AccountingDocument IN @lt_document_range AND a~companycode = @companycode
        AND a~FiscalYear = @fiscalyear
        AND a~businessplace <> '' AND a~accountingdocumenttype IN ('KR','RE')
        AND a~financialaccounttype = 'K' AND a~ClearingJournalEntry = ''
        AND a~paymentreference IS NOT INITIAL
  ORDER BY a~supplier,a~PaymentReference,a~AccountingDocumentType DESCENDING
  INTO TABLE @DATA(it_item).

  DATA business_place TYPE c LENGTH 4.
  DATA acc_doc TYPE c LENGTH 10.
  DATA total_os TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA amt_jiho TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA amt_j101 TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA amt_j102 TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA amt_jiep TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA amt_jrho TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA amt_jsho TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA amt_js01 TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA amt_js02 TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA inv_amt TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA open_amt TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA payment_amount TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA paymentref TYPE i_operationalacctgdocitem-paymentreference.
  DATA total_inv_amt TYPE i_operationalacctgdocitem-amountincompanycodecurrency.
  DATA total_open_amt TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA total_payment_amt TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA row_inv_amt TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA row_open_amt TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA row_payment_amt TYPE i_operationalacctgdocitem-amountincompanycodecurrency .
  DATA document_date TYPE string.
  DATA net_due_date TYPE string.
  DATA payment_reference TYPE i_operationalacctgdocitem-paymentreference.
  DATA payment_ref_check TYPE I_OperationalAcctgDocItem-PaymentReference.
  DATA supplier_no TYPE i_operationalacctgdocitem-supplier.
  DATA supplier_check_no TYPE i_operationalacctgdocitem-supplier.
  DATA remaining_amount TYPE p DECIMALS 2.
  DATA supplier_name TYPE string.
  DATA xml1 TYPE string.
  DATA company_code TYPE c LENGTH 4.


  DATA(lv_xml_item) =

  |<Items>|.

  LOOP AT it_item INTO DATA(wa_item).



    IF supplier_check_no IS INITIAL OR wa_item-supplier = supplier_check_no.
      supplier_check_no = wa_item-Supplier.
      supplier_no = |{ wa_item-supplier ALPHA = OUT }|.
      company_code = wa_item-companycode.
      supplier_name = wa_item-suppliername.
      CLEAR : payment_ref_check.


 LOOP AT it_amount INTO DATA(wa_amt)
     WHERE supplier    = wa_item-Supplier
       AND CompanyCode = wa_item-CompanyCode
       AND FiscalYear  = wa_item-FiscalYear
     GROUP BY wa_amt-businessPlace INTO DATA(g_businessplace).

  " sum amount for each group
  DATA(total) = REDUCE #( INIT lv_sum = 0
                          FOR wa_g IN GROUP g_businessplace
                          NEXT lv_sum = lv_sum + wa_g-amountincompanycodecurrency ).

  CASE g_businessplace.
    WHEN 'JIHO'. amt_jiho = total.
    WHEN 'JI01'. amt_j101 = total.
    WHEN 'JI02'. amt_j102 = total.
    WHEN 'JIEP'. amt_jiep = total.
    WHEN 'JRHO'. amt_jrho = total.
    WHEN 'JSHO'. amt_jsho = total.
    WHEN 'JS01'. amt_js01 = total.
    WHEN 'JS02'. amt_js02 = total.
  ENDCASE.

ENDLOOP.

*********************************************************************

      paymentref = wa_item-paymentreference.

      SELECT FROM i_operationalacctgdocitem as a
      FIELDS SUM( a~amountincompanycodecurrency ) as paid_sum
      WHERE a~paymentreference = @paymentref AND a~accountingdocumenttype IN ('KZ','AB')
      INTO @DATA(pay_amt).

      IF pay_amt IS NOT INITIAL.
        payment_amount = pay_amt.
        row_payment_amt = row_payment_amt + pay_amt.
        total_payment_amt = total_payment_amt + pay_amt.
      ENDIF.

      IF wa_item-accountingdocumenttype = 'KR' OR wa_item-accountingdocumenttype = 'RE'.
        inv_amt = inv_amt + wa_item-withholdingtaxamount + wa_item-amountincompanycodecurrency.
        row_inv_amt = row_inv_amt + inv_amt.
        open_amt = open_amt +  wa_item-amountincompanycodecurrency.
        row_open_amt = row_open_amt + open_amt.
        total_open_amt = total_open_amt + wa_item-amountincompanycodecurrency.
        total_inv_amt = total_inv_amt + wa_item-amountincompanycodecurrency + wa_item-withholdingtaxamount.
      ENDIF.

      document_date = wa_item-documentdate.
      net_due_date = wa_item-netduedate.

      net_due_date = | { net_due_date+6(2) }-{ net_due_date+4(2) }-{ net_due_date(4) } |.
      document_date = | { document_date+6(2) }-{ document_date+4(2) }-{ document_date(4) } |.

      DATA(currency) = wa_item-companycodecurrency.
      remaining_amount = abs( open_amt ) - abs( payment_amount ).

            xml1 = xml1 &&  |<RepeatItemNode>| &&
                    |<PaymentReference>{ paymentref }</PaymentReference>| &&
                    |<InvoiceDate>{ document_date }</InvoiceDate>| &&
                    |<InvoiceDueDate>{ net_due_date }</InvoiceDueDate>| &&
                    |<InvoiceAmount>{ abs( inv_amt ) }</InvoiceAmount>| &&
                    |<OpenAmount>{ abs( open_amt ) }</OpenAmount>| &&
                    |<PaymentAmount>{ abs( payment_amount ) }</PaymentAmount>| &&
                    |<RemainingAmount>{ abs( remaining_amount ) }</RemainingAmount>| &&
                    |<CompanyCode>{ company_code }</CompanyCode>| &&
                    |<Currency>{ currency }</Currency>| &&
                    |</RepeatItemNode>|.

      CLEAR : inv_amt,
             open_amt,
             payment_amount,
             remaining_amount,
             pay_amt.

**************************************************************************************
    ELSE.

      total_os = amt_jiho
             + amt_j101
             + amt_j102
             + amt_jiep
             + amt_jrho
             + amt_jsho
             + amt_js01
             + amt_js02.

      lv_xml_item = lv_xml_item &&
                    |<Item>| &&
                    |<Supplier>{ supplier_no }</Supplier>| &&
                    |<SupplierName>{ supplier_name }</SupplierName>| &&
                    |<AccountingDocument>{ acc_doc }</AccountingDocument>| &&
                    |<AmtJIHO>{ abs( amt_jiho ) }</AmtJIHO>| &&
                    |<AmtJ101>{ abs( amt_j101 ) }</AmtJ101>| &&
                    |<AmtJ102>{ abs( amt_j102 ) }</AmtJ102>| &&
                    |<AmtJIEP>{ abs( amt_jiep ) }</AmtJIEP>| &&
                    |<AmtJRHO>{ abs( amt_jrho ) }</AmtJRHO>| &&
                    |<AmtJSHO>{ abs( amt_jsho ) }</AmtJSHO>| &&
                    |<AmtJS01>{ abs( amt_js01 ) }</AmtJS01>| &&
                    |<AmtJS02>{ abs( amt_js02 ) }</AmtJS02>| &&
                    |<TotalOS>{ abs( total_os ) }</TotalOS>| &&
                    |<RowInvAmount>{ abs( row_inv_amt ) }</RowInvAmount>| &&
                    |<RowOpenAmount>{ abs( row_open_amt ) }</RowOpenAmount>| &&
                    |<RowPaymentAmount>{ abs( row_payment_amt ) }</RowPaymentAmount>| &&
                    xml1 &&
                    |</Item>|.

      CLEAR: amt_j101,
             amt_j102,
             amt_jiep,
             amt_jrho,
             amt_jsho,
             amt_js01,
             amt_js02,
             total_os,
             paymentref,
             inv_amt,
             open_amt,
             total_os,
             payment_amount,
             remaining_amount,
             row_inv_amt,
             row_open_amt,
             row_payment_amt,
             payment_ref_check,
             xml1.

    LOOP AT it_amount INTO wa_amt
     WHERE supplier    = wa_item-Supplier
       AND CompanyCode = wa_item-CompanyCode
       AND FiscalYear  = wa_item-FiscalYear
     GROUP BY wa_amt-businessPlace INTO g_businessplace.

  " sum amount for each group
  total = REDUCE #( INIT lv_sum = 0
                          FOR wa_g IN GROUP g_businessplace
                          NEXT lv_sum = lv_sum + wa_g-amountincompanycodecurrency ).

  CASE g_businessplace.
    WHEN 'JIHO'. amt_jiho = total.
    WHEN 'JI01'. amt_j101 = total.
    WHEN 'JI02'. amt_j102 = total.
    WHEN 'JIEP'. amt_jiep = total.
    WHEN 'JRHO'. amt_jrho = total.
    WHEN 'JSHO'. amt_jsho = total.
    WHEN 'JS01'. amt_js01 = total.
    WHEN 'JS02'. amt_js02 = total.
  ENDCASE.

ENDLOOP.

     IF wa_item-accountingdocumenttype = 'KZ' .
       payment_ref_check = wa_item-paymentreference.
      ENDIF.

        paymentref = wa_item-paymentreference.

      SELECT FROM i_operationalacctgdocitem as a
      FIELDS SUM( a~amountincompanycodecurrency ) as paid_sum
      WHERE a~paymentreference = @paymentref AND a~accountingdocumenttype IN ('KZ','AB')
      INTO @pay_amt.

      IF pay_amt IS NOT INITIAL.
        payment_amount = pay_amt.
        row_payment_amt = row_payment_amt + pay_amt.
        total_payment_amt = total_payment_amt + pay_amt.
      ENDIF.

      IF wa_item-accountingdocumenttype = 'KR' OR wa_item-accountingdocumenttype = 'RE'.
        inv_amt = inv_amt + wa_item-withholdingtaxamount + wa_item-amountincompanycodecurrency.
        row_inv_amt = row_inv_amt + inv_amt.
        open_amt = open_amt +  wa_item-amountincompanycodecurrency.
        row_open_amt = row_open_amt + open_amt.
        total_open_amt = total_open_amt + wa_item-amountincompanycodecurrency.
        total_inv_amt = total_inv_amt + wa_item-amountincompanycodecurrency + wa_item-withholdingtaxamount.
      ENDIF.

      document_date = wa_item-documentdate.
      net_due_date = wa_item-netduedate.

      net_due_date = | { net_due_date+6(2) }-{ net_due_date+4(2) }-{ net_due_date(4) } |.
      document_date = | { document_date+6(2) }-{ document_date+4(2) }-{ document_date(4) } |.

      currency = wa_item-companycodecurrency.
      remaining_amount = abs( open_amt ) - abs( payment_amount ).

            xml1 = xml1 &&  |<RepeatItemNode>| &&
                    |<PaymentReference>{ paymentref }</PaymentReference>| &&
                    |<InvoiceDate>{ document_date }</InvoiceDate>| &&
                    |<InvoiceDueDate>{ net_due_date }</InvoiceDueDate>| &&
                    |<InvoiceAmount>{ abs( inv_amt ) }</InvoiceAmount>| &&
                    |<OpenAmount>{ abs( open_amt ) }</OpenAmount>| &&
                    |<PaymentAmount>{ abs( payment_amount ) }</PaymentAmount>| &&
                    |<RemainingAmount>{ abs( remaining_amount ) }</RemainingAmount>| &&
                    |<CompanyCode>{ company_code }</CompanyCode>| &&
                    |<Currency>{ currency }</Currency>| &&
                    |</RepeatItemNode>|.
        CLEAR : inv_amt,
             open_amt,
             payment_amount,
             remaining_amount,
             pay_amt.

            supplier_no = |{ wa_item-supplier ALPHA = OUT }|.
            supplier_check_no = wa_item-Supplier.
            supplier_name = wa_item-SupplierName.


    ENDIF.

  ENDLOOP.
  total_os = amt_jiho
         + amt_j101
         + amt_j102
         + amt_jiep
         + amt_jrho
         + amt_jsho
         + amt_js01
         + amt_js02.

  lv_xml_item = lv_xml_item &&
                |<Item>| &&
                |<Supplier>{ supplier_no }</Supplier>| &&
                |<SupplierName>{ supplier_name }</SupplierName>| &&
                |<AccountingDocument>{ acc_doc }</AccountingDocument>| &&
                |<AmtJIHO>{ abs( amt_jiho ) }</AmtJIHO>| &&
                |<AmtJ101>{ abs( amt_j101 ) }</AmtJ101>| &&
                |<AmtJ102>{ abs( amt_j102 ) }</AmtJ102>| &&
                |<AmtJIEP>{ abs( amt_jiep ) }</AmtJIEP>| &&
                |<AmtJRHO>{ abs( amt_jrho ) }</AmtJRHO>| &&
                |<AmtJSHO>{ abs( amt_jsho ) }</AmtJSHO>| &&
                |<AmtJS01>{ abs( amt_js01 ) }</AmtJS01>| &&
                |<AmtJS02>{ abs( amt_js02 ) }</AmtJS02>| &&
                |<TotalOS>{ abs( total_os ) }</TotalOS>| &&
                |<RowInvAmount>{ abs( row_inv_amt ) }</RowInvAmount>| &&
                |<RowOpenAmount>{ abs( row_open_amt ) }</RowOpenAmount>| &&
                |<RowPaymentAmount>{ abs( row_payment_amt ) }</RowPaymentAmount>| &&
                xml1 &&
                |</Item>|.

  lv_xml_item = lv_xml_item && |</Items>|.

  DATA(lv_footer) = | <TotalInvoiceAmount>{ abs( total_inv_amt ) }</TotalInvoiceAmount>| &&
                    | <TotalOpenAmount>{ abs( total_open_amt ) }</TotalOpenAmount>| &&
                    | <TotalPaymentAmount>{ abs( total_payment_amt ) }</TotalPaymentAmount>| &&

                    |</Form>|.

  DATA present_date TYPE string.
  present_date = cl_abap_context_info=>get_system_date( ).
  present_date = | { present_date+6(2) }-{ present_date+4(2) }-{ present_date(4) } |.

  DATA(lv_xml) = |<Form>| &&
  |<Date>{ present_date }</Date>|.

  lv_xml = lv_xml && lv_xml_item && lv_footer.

  CALL METHOD zcl_ads_print=>getpdf(
    EXPORTING
      xmldata  = lv_xml
      template = lc_template_name
    RECEIVING
      result   = result12 ).


ENDMETHOD.


ENDCLASS.
