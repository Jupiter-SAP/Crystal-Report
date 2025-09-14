class ZCL_HTTP_CRYSTALREPORT definition
  public
  create public .

public section.

  interfaces IF_HTTP_SERVICE_EXTENSION .
protected section.
private section.
ENDCLASS.



CLASS ZCL_HTTP_CRYSTALREPORT IMPLEMENTATION.


  method IF_HTTP_SERVICE_EXTENSION~HANDLE_REQUEST.
  DATA: pdf2 TYPE string.
  DATA(req) = request->get_form_fields( ).
    response->set_header_field( i_name = 'Access-Control-Allow-Origin' i_value = '*' ).
    response->set_header_field( i_name = 'Access-Control-Allow-Credentials' i_value = 'true' ).

    DATA(companycode) = VALUE #( req[ name = 'companycode' ]-value OPTIONAL ).
    DATA(document) = VALUE #( req[ name = 'documentno' ]-value OPTIONAL ).
    DATA(fiscalyear) = VALUE #( req[ name = 'fiscalyear' ]-value OPTIONAL ).

    TRY.

    pdf2 = ZCL_CRYSTAL_XML=>read_posts(
              companycode      = companycode
              document         = document
              fiscalyear       = fiscalyear
            ).

    response->set_text( pdf2 ).

    CATCH cx_root INTO DATA(lx_root).
        response->set_status( i_code = 500 ). " Internal Server Error
        response->set_text( |System error: { lx_root->get_text( ) }| ).
        RETURN.
    ENDTRY.

  endmethod.

ENDCLASS.
