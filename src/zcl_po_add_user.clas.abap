CLASS zcl_po_add_user DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.



CLASS ZCL_PO_ADD_USER IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    DELETE FROM zdb_mm_po_usr.
    INSERT zdb_mm_po_usr FROM TABLE @( VALUE #(
      ( uname = 'CB9980000000' )
      ( uname = 'CB9980000013' ) ) ).
    COMMIT WORK.

    SELECT uname FROM zdb_mm_po_usr INTO TABLE @DATA(lt_users).
    LOOP AT lt_users INTO DATA(ls_user).
      out->write( |Entry: [{ ls_user-uname }]| ).
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
