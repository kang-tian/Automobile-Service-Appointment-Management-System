-- Clear everything!!! --
BEGIN
  -- Drop Views
  FOR v IN (SELECT view_name FROM user_views) LOOP
    EXECUTE IMMEDIATE 'DROP VIEW "' || v.view_name || '"';
  END LOOP;

  -- Drop Triggers
  FOR t IN (SELECT trigger_name FROM user_triggers) LOOP
    EXECUTE IMMEDIATE 'DROP TRIGGER "' || t.trigger_name || '"';
  END LOOP;

  -- Drop Procedures
  FOR p IN (SELECT object_name FROM user_objects WHERE object_type = 'PROCEDURE') LOOP
    EXECUTE IMMEDIATE 'DROP PROCEDURE "' || p.object_name || '"';
  END LOOP;

  -- Drop Functions
  FOR f IN (SELECT object_name FROM user_objects WHERE object_type = 'FUNCTION') LOOP
    EXECUTE IMMEDIATE 'DROP FUNCTION "' || f.object_name || '"';
  END LOOP;

  -- Drop Packages
  FOR pkg IN (SELECT object_name FROM user_objects WHERE object_type = 'PACKAGE') LOOP
    EXECUTE IMMEDIATE 'DROP PACKAGE "' || pkg.object_name || '"';
  END LOOP;

  -- Drop Sequences
  FOR s IN (SELECT sequence_name FROM user_sequences) LOOP
    EXECUTE IMMEDIATE 'DROP SEQUENCE "' || s.sequence_name || '"';
  END LOOP;

  -- Drop Tables
  FOR t IN (SELECT table_name FROM user_tables) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE "' || t.table_name || '" CASCADE CONSTRAINTS';
  END LOOP;

  DBMS_OUTPUT.PUT_LINE('✅ Schema cleanup complete.');

EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('❌ Error during cleanup: ' || SQLERRM);
    RAISE;
END;
/


------------------------------------------------------------
-- DROP EXISTING OBJECTS (safe re-run)
------------------------------------------------------------

-- Sequences
BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_customer_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Main table
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Customer CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Lookup tables
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE FirstNames CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE LastNames CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE DatesOfBirth CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE PhoneNumbers CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Emails CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE FullAddresses CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Association tables
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Customer_FirstName CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Customer_LastName CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Customer_DOB CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Customer_Phone CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Customer_Email CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Customer_Address CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- View
BEGIN
    EXECUTE IMMEDIATE 'DROP VIEW Customer_View';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

------------------------------------------------------------
-- SEQUENCE
------------------------------------------------------------
CREATE SEQUENCE seq_customer_id
    START WITH 100
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

------------------------------------------------------------
-- MAIN CUSTOMER TABLE
------------------------------------------------------------
CREATE TABLE Customer (
    CustomerID NUMBER PRIMARY KEY,
    RemoveTag VARCHAR2(10) NULL
);

------------------------------------------------------------
-- LOOKUP TABLES
------------------------------------------------------------
CREATE TABLE FirstNames (
    FirstNameID NUMBER PRIMARY KEY,
    FirstName   VARCHAR2(50) NOT NULL
);

CREATE TABLE LastNames (
    LastNameID NUMBER PRIMARY KEY,
    LastName   VARCHAR2(50) NOT NULL
);

CREATE TABLE DatesOfBirth (
    DOBID NUMBER PRIMARY KEY,
    DateOfBirth DATE NOT NULL
);

CREATE TABLE PhoneNumbers (
    PhoneID NUMBER PRIMARY KEY,
    Phone   VARCHAR2(20) NOT NULL
);

CREATE TABLE Emails (
    EmailID NUMBER PRIMARY KEY,
    Email   VARCHAR2(100) NOT NULL
);

CREATE TABLE FullAddresses (
    AddressID NUMBER PRIMARY KEY,
    FullAddress VARCHAR2(200) NOT NULL
);

------------------------------------------------------------
-- ASSOCIATION TABLES (with history)
------------------------------------------------------------
CREATE TABLE Customer_FirstName (
    CustomerID NUMBER NOT NULL,
    FirstNameID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_cust_fname PRIMARY KEY (CustomerID, FirstNameID, StartDate),
    CONSTRAINT fk_cfname_customer FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
    CONSTRAINT fk_cfname_fname FOREIGN KEY (FirstNameID) REFERENCES FirstNames(FirstNameID)
);

CREATE TABLE Customer_LastName (
    CustomerID NUMBER NOT NULL,
    LastNameID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_cust_lname PRIMARY KEY (CustomerID, LastNameID, StartDate),
    CONSTRAINT fk_clname_customer FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
    CONSTRAINT fk_clname_lname FOREIGN KEY (LastNameID) REFERENCES LastNames(LastNameID)
);

CREATE TABLE Customer_DOB (
    CustomerID NUMBER NOT NULL,
    DOBID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_cust_dob PRIMARY KEY (CustomerID, DOBID, StartDate),
    CONSTRAINT fk_cdob_customer FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
    CONSTRAINT fk_cdob_dob FOREIGN KEY (DOBID) REFERENCES DatesOfBirth(DOBID)
);

CREATE TABLE Customer_Phone (
    CustomerID NUMBER NOT NULL,
    PhoneID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_cust_phone PRIMARY KEY (CustomerID, PhoneID, StartDate),
    CONSTRAINT fk_cphone_customer FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
    CONSTRAINT fk_cphone_phone FOREIGN KEY (PhoneID) REFERENCES PhoneNumbers(PhoneID)
);

CREATE TABLE Customer_Email (
    CustomerID NUMBER NOT NULL,
    EmailID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_cust_email PRIMARY KEY (CustomerID, EmailID, StartDate),
    CONSTRAINT fk_cemail_customer FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
    CONSTRAINT fk_cemail_email FOREIGN KEY (EmailID) REFERENCES Emails(EmailID)
);

CREATE TABLE Customer_Address (
    CustomerID NUMBER NOT NULL,
    AddressID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_cust_address PRIMARY KEY (CustomerID, AddressID, StartDate),
    CONSTRAINT fk_caddr_customer FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
    CONSTRAINT fk_caddr_address FOREIGN KEY (AddressID) REFERENCES FullAddresses(AddressID)
);

------------------------------------------------------------
-- CUSTOMER VIEW (shows only active values)
------------------------------------------------------------
CREATE OR REPLACE VIEW Customer_View AS
SELECT 
    c.CustomerID,
    fn.FirstName,
    ln.LastName,
    dob.DateOfBirth,
    ph.Phone,
    em.Email,
    ad.FullAddress
FROM Customer c
LEFT JOIN Customer_FirstName cfn 
       ON c.CustomerID = cfn.CustomerID AND cfn.EndDate IS NULL
LEFT JOIN FirstNames fn 
       ON cfn.FirstNameID = fn.FirstNameID
LEFT JOIN Customer_LastName cln 
       ON c.CustomerID = cln.CustomerID AND cln.EndDate IS NULL
LEFT JOIN LastNames ln 
       ON cln.LastNameID = ln.LastNameID
LEFT JOIN Customer_DOB cdob 
       ON c.CustomerID = cdob.CustomerID AND cdob.EndDate IS NULL
LEFT JOIN DatesOfBirth dob 
       ON cdob.DOBID = dob.DOBID
LEFT JOIN Customer_Phone cph 
       ON c.CustomerID = cph.CustomerID AND cph.EndDate IS NULL
LEFT JOIN PhoneNumbers ph 
       ON cph.PhoneID = ph.PhoneID
LEFT JOIN Customer_Email cem 
       ON c.CustomerID = cem.CustomerID AND cem.EndDate IS NULL
LEFT JOIN Emails em 
       ON cem.EmailID = em.EmailID
LEFT JOIN Customer_Address cad 
       ON c.CustomerID = cad.CustomerID AND cad.EndDate IS NULL
LEFT JOIN FullAddresses ad 
       ON cad.AddressID = ad.AddressID
WHERE c.RemoveTag IS NULL;
       

------------------------------------------------------------
-- DROP EXISTING VEHICLE OBJECTS (safe re-run)
------------------------------------------------------------

-- Sequence
BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_vehicle_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Main Vehicle table
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Vehicle CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Lookup tables
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE VehicleMakes CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE VehicleYears CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE VehicleModels CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE VehicleVINs CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE VehiclePlates CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Association tables
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Vehicle_Make CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Vehicle_Year CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Vehicle_Model CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Vehicle_VIN CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Vehicle_Plate CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- View
BEGIN
    EXECUTE IMMEDIATE 'DROP VIEW Vehicle_View';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

------------------------------------------------------------
-- SEQUENCE
------------------------------------------------------------
CREATE SEQUENCE seq_vehicle_id
    START WITH 100
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

------------------------------------------------------------
-- MAIN VEHICLE TABLE
------------------------------------------------------------
CREATE TABLE Vehicle (
    VehicleID NUMBER PRIMARY KEY,
    CustomerID NUMBER NOT NULL,
    RemoveTag VARCHAR2(10) NULL,
    CONSTRAINT fk_vehicle_customer FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID)
);

------------------------------------------------------------
-- LOOKUP TABLES
------------------------------------------------------------
CREATE TABLE VehicleMakes (
    MakeID NUMBER PRIMARY KEY,
    Make   VARCHAR2(50) NOT NULL
);

CREATE TABLE VehicleYears (
    YearID NUMBER PRIMARY KEY,
    VehicleYear NUMBER(4) NOT NULL
);

CREATE TABLE VehicleModels (
    ModelID NUMBER PRIMARY KEY,
    Model   VARCHAR2(50) NOT NULL
);

CREATE TABLE VehicleVINs (
    VINID NUMBER PRIMARY KEY,
    VIN   VARCHAR2(20) NOT NULL
);

CREATE TABLE VehiclePlates (
    PlateID NUMBER PRIMARY KEY,
    Plate   VARCHAR2(20) NOT NULL
);

------------------------------------------------------------
-- ASSOCIATION TABLES (with history)
------------------------------------------------------------
CREATE TABLE Vehicle_Make (
    VehicleID NUMBER NOT NULL,
    MakeID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_vehicle_make PRIMARY KEY (VehicleID, MakeID, StartDate),
    CONSTRAINT fk_vmake_vehicle FOREIGN KEY (VehicleID) REFERENCES Vehicle(VehicleID),
    CONSTRAINT fk_vmake_make FOREIGN KEY (MakeID) REFERENCES VehicleMakes(MakeID)
);

CREATE TABLE Vehicle_Year (
    VehicleID NUMBER NOT NULL,
    YearID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_vehicle_year PRIMARY KEY (VehicleID, YearID, StartDate),
    CONSTRAINT fk_vyear_vehicle FOREIGN KEY (VehicleID) REFERENCES Vehicle(VehicleID),
    CONSTRAINT fk_vyear_year FOREIGN KEY (YearID) REFERENCES VehicleYears(YearID)
);

CREATE TABLE Vehicle_Model (
    VehicleID NUMBER NOT NULL,
    ModelID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_vehicle_model PRIMARY KEY (VehicleID, ModelID, StartDate),
    CONSTRAINT fk_vmodel_vehicle FOREIGN KEY (VehicleID) REFERENCES Vehicle(VehicleID),
    CONSTRAINT fk_vmodel_model FOREIGN KEY (ModelID) REFERENCES VehicleModels(ModelID)
);

CREATE TABLE Vehicle_VIN (
    VehicleID NUMBER NOT NULL,
    VINID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_vehicle_vin PRIMARY KEY (VehicleID, VINID, StartDate),
    CONSTRAINT fk_vvin_vehicle FOREIGN KEY (VehicleID) REFERENCES Vehicle(VehicleID),
    CONSTRAINT fk_vvin_vin FOREIGN KEY (VINID) REFERENCES VehicleVINs(VINID)
);

CREATE TABLE Vehicle_Plate (
    VehicleID NUMBER NOT NULL,
    PlateID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_vehicle_plate PRIMARY KEY (VehicleID, PlateID, StartDate),
    CONSTRAINT fk_vplate_vehicle FOREIGN KEY (VehicleID) REFERENCES Vehicle(VehicleID),
    CONSTRAINT fk_vplate_plate FOREIGN KEY (PlateID) REFERENCES VehiclePlates(PlateID)
);

------------------------------------------------------------
-- VEHICLE VIEW (shows only active values)
------------------------------------------------------------
CREATE OR REPLACE VIEW Vehicle_View AS
SELECT 
    v.VehicleID,
    v.CustomerID,
    mk.Make,
    yr.VehicleYear,
    md.Model,
    vn.VIN,
    pl.Plate
FROM Vehicle v
LEFT JOIN Vehicle_Make vm 
       ON v.VehicleID = vm.VehicleID AND vm.EndDate IS NULL
LEFT JOIN VehicleMakes mk 
       ON vm.MakeID = mk.MakeID
LEFT JOIN Vehicle_Year vy 
       ON v.VehicleID = vy.VehicleID AND vy.EndDate IS NULL
LEFT JOIN VehicleYears yr 
       ON vy.YearID = yr.YearID
LEFT JOIN Vehicle_Model vmd 
       ON v.VehicleID = vmd.VehicleID AND vmd.EndDate IS NULL
LEFT JOIN VehicleModels md 
       ON vmd.ModelID = md.ModelID
LEFT JOIN Vehicle_VIN vvn 
       ON v.VehicleID = vvn.VehicleID AND vvn.EndDate IS NULL
LEFT JOIN VehicleVINs vn 
       ON vvn.VINID = vn.VINID
LEFT JOIN Vehicle_Plate vpl 
       ON v.VehicleID = vpl.VehicleID AND vpl.EndDate IS NULL
LEFT JOIN VehiclePlates pl 
       ON vpl.PlateID = pl.PlateID
WHERE v.RemoveTag IS NULL;
       
       
       
------------------------------------------------------------
-- DROP EXISTING APPOINTMENT OBJECTS (safe re-run)
------------------------------------------------------------

-- Sequence
BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_appointment_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Main Appointment table
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Appointment CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Lookup tables
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE AppointmentStatuses CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE AppointmentDates CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE AppointmentLocations CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Association tables
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Appointment_Status CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Appointment_Date CASCADE CONSTRAINTS';
    EXECUTE IMMEDIATE 'DROP TABLE Appointment_Location CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- ServiceType table (drop old if exists)
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE ServiceType CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- View
BEGIN
    EXECUTE IMMEDIATE 'DROP VIEW Appointment_View';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

------------------------------------------------------------
-- SEQUENCE
------------------------------------------------------------
CREATE SEQUENCE seq_appointment_id
    START WITH 100
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

------------------------------------------------------------
-- MAIN APPOINTMENT TABLE
------------------------------------------------------------
CREATE TABLE Appointment (
    AppointmentID NUMBER PRIMARY KEY,
    CustomerID NUMBER NOT NULL,
    VehicleID NUMBER NOT NULL,
    ServiceID NUMBER NOT NULL,
    RemoveTag VARCHAR2(10) NULL,
    CONSTRAINT fk_appt_customer FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
    CONSTRAINT fk_appt_vehicle FOREIGN KEY (VehicleID) REFERENCES Vehicle(VehicleID)
);

------------------------------------------------------------
-- SERVICE TYPE LOOKUP (linked to Appointment)
------------------------------------------------------------
CREATE TABLE ServiceType (
    ServiceID NUMBER PRIMARY KEY,
    ServiceCategory VARCHAR2(100) NOT NULL
);

INSERT INTO ServiceType (ServiceID, ServiceCategory) VALUES (1, 'Engine');
INSERT INTO ServiceType (ServiceID, ServiceCategory) VALUES (2, 'Tire');
INSERT INTO ServiceType (ServiceID, ServiceCategory) VALUES (3, 'Battery');
INSERT INTO ServiceType (ServiceID, ServiceCategory) VALUES (4, 'Others');
COMMIT;

------------------------------------------------------------
-- LOOKUP TABLES
------------------------------------------------------------
CREATE TABLE AppointmentStatuses (
    StatusID NUMBER PRIMARY KEY,
    Status VARCHAR2(50) NOT NULL
);

CREATE TABLE AppointmentDates (
    DateID NUMBER PRIMARY KEY,
    ApptDate DATE NOT NULL
);

CREATE TABLE AppointmentLocations (
    LocationID NUMBER PRIMARY KEY,
    Location VARCHAR2(100) NOT NULL
);

------------------------------------------------------------
-- ASSOCIATION TABLES (with history)
------------------------------------------------------------
CREATE TABLE Appointment_Status (
    AppointmentID NUMBER NOT NULL,
    StatusID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_appt_status PRIMARY KEY (AppointmentID, StatusID, StartDate),
    CONSTRAINT fk_astatus_appt FOREIGN KEY (AppointmentID) REFERENCES Appointment(AppointmentID),
    CONSTRAINT fk_astatus_status FOREIGN KEY (StatusID) REFERENCES AppointmentStatuses(StatusID)
);

CREATE TABLE Appointment_Date (
    AppointmentID NUMBER NOT NULL,
    DateID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_appt_date PRIMARY KEY (AppointmentID, DateID, StartDate),
    CONSTRAINT fk_adate_appt FOREIGN KEY (AppointmentID) REFERENCES Appointment(AppointmentID),
    CONSTRAINT fk_adate_date FOREIGN KEY (DateID) REFERENCES AppointmentDates(DateID)
);

CREATE TABLE Appointment_Location (
    AppointmentID NUMBER NOT NULL,
    LocationID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate   DATE NULL,
    Notes     VARCHAR2(200) NULL,
    CONSTRAINT pk_appt_location PRIMARY KEY (AppointmentID, LocationID, StartDate),
    CONSTRAINT fk_alocation_appt FOREIGN KEY (AppointmentID) REFERENCES Appointment(AppointmentID),
    CONSTRAINT fk_alocation_location FOREIGN KEY (LocationID) REFERENCES AppointmentLocations(LocationID)
);

------------------------------------------------------------
-- APPOINTMENT VIEW (shows only active values, joins ServiceType)
------------------------------------------------------------
CREATE OR REPLACE VIEW Appointment_View AS
SELECT 
    a.AppointmentID,
    a.CustomerID,
    a.VehicleID,
    a.ServiceID,  -- Now directly show ServiceID instead of ServiceCategory
    s.Status,
    d.ApptDate,
    l.Location
FROM Appointment a
LEFT JOIN Appointment_Status ast 
       ON a.AppointmentID = ast.AppointmentID AND ast.EndDate IS NULL
LEFT JOIN AppointmentStatuses s 
       ON ast.StatusID = s.StatusID
LEFT JOIN Appointment_Date ad 
       ON a.AppointmentID = ad.AppointmentID AND ad.EndDate IS NULL
LEFT JOIN AppointmentDates d 
       ON ad.DateID = d.DateID
LEFT JOIN Appointment_Location al 
       ON a.AppointmentID = al.AppointmentID AND al.EndDate IS NULL
LEFT JOIN AppointmentLocations l 
       ON al.LocationID = l.LocationID
WHERE a.RemoveTag IS NULL;
 
       
------------------------------------------------------------
-- DROP EXISTING SERVICE DETAIL OBJECTS (safe re-run)
------------------------------------------------------------
-- ============================
-- TireServiceDetailed
-- ============================

BEGIN
    EXECUTE IMMEDIATE 'DROP VIEW TireServiceDetailed_View';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE TireService_TireType';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE TireTypes';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE TireServiceDetailed';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

CREATE TABLE TireServiceDetailed (
    AppointmentID NUMBER PRIMARY KEY
);

CREATE TABLE TireTypes (
    TireTypeID NUMBER PRIMARY KEY,
    TireType VARCHAR2(50) UNIQUE NOT NULL
);

CREATE TABLE TireService_TireType (
    AppointmentID NUMBER NOT NULL,
    TireTypeID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate DATE,
    Notes VARCHAR2(200),

    CONSTRAINT pk_tireservice_tiretype PRIMARY KEY (AppointmentID, TireTypeID, StartDate),
    CONSTRAINT fk_tireservice_detailed FOREIGN KEY (AppointmentID) REFERENCES TireServiceDetailed (AppointmentID),
    CONSTRAINT fk_tiretype FOREIGN KEY (TireTypeID) REFERENCES TireTypes (TireTypeID)
);

CREATE OR REPLACE VIEW TireServiceDetailed_View AS
SELECT tsd.AppointmentID, tt.TireType
FROM TireServiceDetailed tsd
LEFT JOIN TireService_TireType tst ON tsd.AppointmentID = tst.AppointmentID AND tst.EndDate IS NULL
LEFT JOIN TireTypes tt ON tst.TireTypeID = tt.TireTypeID;

-- ============================
-- EngineServiceDetailed
-- ============================

BEGIN
    EXECUTE IMMEDIATE 'DROP VIEW EngineServiceDetailed_View';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE EngineService_EngineType';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE EngineServiceTypes';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE EngineServiceDetailed';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

CREATE TABLE EngineServiceDetailed (
    AppointmentID NUMBER PRIMARY KEY
);

CREATE TABLE EngineServiceTypes (
    EngineTypeID NUMBER PRIMARY KEY,
    EngineType VARCHAR2(50) UNIQUE NOT NULL
);

CREATE TABLE EngineService_EngineType (
    AppointmentID NUMBER NOT NULL,
    EngineTypeID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate DATE,
    Notes VARCHAR2(200),

    CONSTRAINT pk_engineservice_enginetype PRIMARY KEY (AppointmentID, EngineTypeID, StartDate),
    CONSTRAINT fk_engineservice_detailed FOREIGN KEY (AppointmentID) REFERENCES EngineServiceDetailed (AppointmentID),
    CONSTRAINT fk_enginetype FOREIGN KEY (EngineTypeID) REFERENCES EngineServiceTypes (EngineTypeID)
);

CREATE OR REPLACE VIEW EngineServiceDetailed_View AS
SELECT esd.AppointmentID, est.EngineType
FROM EngineServiceDetailed esd
LEFT JOIN EngineService_EngineType eset ON esd.AppointmentID = eset.AppointmentID AND eset.EndDate IS NULL
LEFT JOIN EngineServiceTypes est ON eset.EngineTypeID = est.EngineTypeID;

-- ============================
-- BatteryServiceDetailed
-- ============================

BEGIN
    EXECUTE IMMEDIATE 'DROP VIEW BatteryServiceDetailed_View';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE BatteryService_BatteryType';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE BatteryTypes';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE BatteryServiceDetailed';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

CREATE TABLE BatteryServiceDetailed (
    AppointmentID NUMBER PRIMARY KEY
);

CREATE TABLE BatteryTypes (
    BatteryTypeID NUMBER PRIMARY KEY,
    BatteryType VARCHAR2(50) UNIQUE NOT NULL
);

CREATE TABLE BatteryService_BatteryType (
    AppointmentID NUMBER NOT NULL,
    BatteryTypeID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate DATE,
    Notes VARCHAR2(200),

    CONSTRAINT pk_batteryservice_batterytype PRIMARY KEY (AppointmentID, BatteryTypeID, StartDate),
    CONSTRAINT fk_batteryservice_detailed FOREIGN KEY (AppointmentID) REFERENCES BatteryServiceDetailed (AppointmentID),
    CONSTRAINT fk_batterytype FOREIGN KEY (BatteryTypeID) REFERENCES BatteryTypes (BatteryTypeID)
);

CREATE OR REPLACE VIEW BatteryServiceDetailed_View AS
SELECT bsd.AppointmentID, bt.BatteryType
FROM BatteryServiceDetailed bsd
LEFT JOIN BatteryService_BatteryType bsbt ON bsd.AppointmentID = bsbt.AppointmentID AND bsbt.EndDate IS NULL
LEFT JOIN BatteryTypes bt ON bsbt.BatteryTypeID = bt.BatteryTypeID;

-- ============================
-- OtherServiceDetailed
-- ============================

BEGIN
    EXECUTE IMMEDIATE 'DROP VIEW OtherServiceDetailed_View';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE OtherService_OtherType';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE OtherServiceTypes';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE OtherServiceDetailed';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

CREATE TABLE OtherServiceDetailed (
    AppointmentID NUMBER PRIMARY KEY
);

CREATE TABLE OtherServiceTypes (
    OtherTypeID NUMBER PRIMARY KEY,
    OtherType VARCHAR2(50) UNIQUE NOT NULL
);

CREATE TABLE OtherService_OtherType (
    AppointmentID NUMBER NOT NULL,
    OtherTypeID NUMBER NOT NULL,
    StartDate DATE DEFAULT SYSDATE NOT NULL,
    EndDate DATE,
    Notes VARCHAR2(200),

    CONSTRAINT pk_otherservice_othertype PRIMARY KEY (AppointmentID, OtherTypeID, StartDate),
    CONSTRAINT fk_otherservice_detailed FOREIGN KEY (AppointmentID) REFERENCES OtherServiceDetailed (AppointmentID),
    CONSTRAINT fk_othertype FOREIGN KEY (OtherTypeID) REFERENCES OtherServiceTypes (OtherTypeID)
);

CREATE OR REPLACE VIEW OtherServiceDetailed_View AS
SELECT osd.AppointmentID, ost.OtherType
FROM OtherServiceDetailed osd
LEFT JOIN OtherService_OtherType osot ON osd.AppointmentID = osot.AppointmentID AND osot.EndDate IS NULL
LEFT JOIN OtherServiceTypes ost ON osot.OtherTypeID = ost.OtherTypeID;

-----------

------------------------------------------------------------
-- DROP AND CREATE REQUIRED SEQUENCES
------------------------------------------------------------

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE Appointment_seq';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE Appointment_seq
    START WITH 100
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;


BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_firstname_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_firstname_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_lastname_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_lastname_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_dob_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_dob_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_phone_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_phone_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_email_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_email_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_address_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_address_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_make_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_make_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_year_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_year_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_model_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_model_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_vin_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_vin_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_plate_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_plate_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;



BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_status_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_status_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_date_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_date_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_location_id';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_location_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;


------------------------------------------------------------
-- PACKAGE SPEC
------------------------------------------------------------
CREATE OR REPLACE PACKAGE SVC_HISTORY_PKG AS

  -- CUSTOMER procedures
  PROCEDURE insert_customer(
    p_FirstName   VARCHAR2,
    p_LastName    VARCHAR2,
    p_DOB         DATE,
    p_Phone       VARCHAR2,
    p_Email       VARCHAR2,
    p_Address     VARCHAR2
  );

  PROCEDURE update_customer(
    p_CustomerID  NUMBER,
    p_Field       VARCHAR2,
    p_NewValue    VARCHAR2
  );

  PROCEDURE delete_customer(
    p_CustomerID  NUMBER
  );

  -- VEHICLE procedures
  PROCEDURE insert_vehicle(
    p_CustomerID  NUMBER,
    p_Make        VARCHAR2,
    p_Year        NUMBER,
    p_Model       VARCHAR2,
    p_VIN         VARCHAR2,
    p_Plate       VARCHAR2
  );

  PROCEDURE update_vehicle(
    p_VehicleID   NUMBER,
    p_Field       VARCHAR2,
    p_NewValue    VARCHAR2
  );

  PROCEDURE delete_vehicle(
    p_VehicleID   NUMBER
  );

  -- APPOINTMENT procedures
  PROCEDURE insert_appointment(
    p_CustomerID  NUMBER,
    p_VehicleID   NUMBER,
    p_Status      VARCHAR2,
    p_Date        DATE,
    p_Location    VARCHAR2,
    p_ServiceID   NUMBER
  );

  PROCEDURE update_appointment(
    p_AppointmentID NUMBER,
    p_Field         VARCHAR2,
    p_NewValue      VARCHAR2
  );

  PROCEDURE delete_appointment(
    p_AppointmentID NUMBER
  );

END SVC_HISTORY_PKG;
/

CREATE OR REPLACE PACKAGE BODY SVC_HISTORY_PKG AS

  ----------------------------------------------------------------
  -- CUSTOMER and VEHICLE procedures here (assumed implemented)
  -- You said these already work, so skipping to APPOINTMENT parts
  ----------------------------------------------------------------
----------------------------------------------------------------
  -- CUSTOMER INSERT
  ----------------------------------------------------------------
  PROCEDURE insert_customer(
    p_FirstName   VARCHAR2,
    p_LastName    VARCHAR2,
    p_DOB         DATE,
    p_Phone       VARCHAR2,
    p_Email       VARCHAR2,
    p_Address     VARCHAR2
  ) IS
    v_CustID NUMBER;
    v_FNID   NUMBER;
    v_LNID   NUMBER;
    v_DOBID  NUMBER;
    v_PHID   NUMBER;
    v_EMID   NUMBER;
    v_ADID   NUMBER;
  BEGIN
    DBMS_OUTPUT.PUT_LINE('Inserting new customer...');
    
    SELECT seq_customer_id.NEXTVAL INTO v_CustID FROM dual;
    INSERT INTO Customer(CustomerID) VALUES (v_CustID);

    -- FirstName
    SELECT NVL(MAX(FirstNameID),0)+1 INTO v_FNID FROM FirstNames;
    INSERT INTO FirstNames VALUES (v_FNID, p_FirstName);
    INSERT INTO Customer_FirstName(CustomerID, FirstNameID, StartDate) VALUES (v_CustID, v_FNID, SYSDATE);

    -- LastName
    SELECT NVL(MAX(LastNameID),0)+1 INTO v_LNID FROM LastNames;
    INSERT INTO LastNames VALUES (v_LNID, p_LastName);
    INSERT INTO Customer_LastName(CustomerID, LastNameID, StartDate) VALUES (v_CustID, v_LNID, SYSDATE);

    -- DOB
    SELECT NVL(MAX(DOBID),0)+1 INTO v_DOBID FROM DatesOfBirth;
    INSERT INTO DatesOfBirth VALUES (v_DOBID, p_DOB);
    INSERT INTO Customer_DOB(CustomerID, DOBID, StartDate) VALUES (v_CustID, v_DOBID, SYSDATE);

    -- Phone
    SELECT NVL(MAX(PhoneID),0)+1 INTO v_PHID FROM PhoneNumbers;
    INSERT INTO PhoneNumbers VALUES (v_PHID, p_Phone);
    INSERT INTO Customer_Phone(CustomerID, PhoneID, StartDate) VALUES (v_CustID, v_PHID, SYSDATE);

    -- Email
    SELECT NVL(MAX(EmailID),0)+1 INTO v_EMID FROM Emails;
    INSERT INTO Emails VALUES (v_EMID, p_Email);
    INSERT INTO Customer_Email(CustomerID, EmailID, StartDate) VALUES (v_CustID, v_EMID, SYSDATE);

    -- Address
    SELECT NVL(MAX(AddressID),0)+1 INTO v_ADID FROM FullAddresses;
    INSERT INTO FullAddresses VALUES (v_ADID, p_Address);
    INSERT INTO Customer_Address(CustomerID, AddressID, StartDate) VALUES (v_CustID, v_ADID, SYSDATE);

    DBMS_OUTPUT.PUT_LINE('Customer inserted successfully. ID: ' || v_CustID);
  END insert_customer;

  ----------------------------------------------------------------
  -- CUSTOMER UPDATE (handles one field at a time)
  ----------------------------------------------------------------
  PROCEDURE update_customer(
    p_CustomerID  NUMBER,
    p_Field       VARCHAR2,
    p_NewValue    VARCHAR2
  ) IS
    v_NewID NUMBER;
  BEGIN
    DBMS_OUTPUT.PUT_LINE('Updating customer ' || p_CustomerID || ', field ' || p_Field);

    IF UPPER(p_Field) = 'FIRSTNAME' THEN
      -- End current active first name
      UPDATE Customer_FirstName SET EndDate = SYSDATE WHERE CustomerID = p_CustomerID AND EndDate IS NULL;
      -- Insert new FirstName record
      SELECT NVL(MAX(FirstNameID),0)+1 INTO v_NewID FROM FirstNames;
      INSERT INTO FirstNames VALUES (v_NewID, p_NewValue);
      -- Insert new association
      INSERT INTO Customer_FirstName(CustomerID, FirstNameID, StartDate) VALUES (p_CustomerID, v_NewID, SYSDATE);

    ELSIF UPPER(p_Field) = 'LASTNAME' THEN
      UPDATE Customer_LastName SET EndDate = SYSDATE WHERE CustomerID = p_CustomerID AND EndDate IS NULL;
      SELECT NVL(MAX(LastNameID),0)+1 INTO v_NewID FROM LastNames;
      INSERT INTO LastNames VALUES (v_NewID, p_NewValue);
      INSERT INTO Customer_LastName(CustomerID, LastNameID, StartDate) VALUES (p_CustomerID, v_NewID, SYSDATE);

    ELSIF UPPER(p_Field) = 'DATEOFBIRTH' THEN
      UPDATE Customer_DOB SET EndDate = SYSDATE WHERE CustomerID = p_CustomerID AND EndDate IS NULL;
      SELECT NVL(MAX(DOBID),0)+1 INTO v_NewID FROM DatesOfBirth;
      INSERT INTO DatesOfBirth VALUES (v_NewID, TO_DATE(p_NewValue, 'YYYY-MM-DD'));
      INSERT INTO Customer_DOB(CustomerID, DOBID, StartDate) VALUES (p_CustomerID, v_NewID, SYSDATE);

    ELSIF UPPER(p_Field) = 'PHONE' THEN
      UPDATE Customer_Phone SET EndDate = SYSDATE WHERE CustomerID = p_CustomerID AND EndDate IS NULL;
      SELECT NVL(MAX(PhoneID),0)+1 INTO v_NewID FROM PhoneNumbers;
      INSERT INTO PhoneNumbers VALUES (v_NewID, p_NewValue);
      INSERT INTO Customer_Phone(CustomerID, PhoneID, StartDate) VALUES (p_CustomerID, v_NewID, SYSDATE);

    ELSIF UPPER(p_Field) = 'EMAIL' THEN
      UPDATE Customer_Email SET EndDate = SYSDATE WHERE CustomerID = p_CustomerID AND EndDate IS NULL;
      SELECT NVL(MAX(EmailID),0)+1 INTO v_NewID FROM Emails;
      INSERT INTO Emails VALUES (v_NewID, p_NewValue);
      INSERT INTO Customer_Email(CustomerID, EmailID, StartDate) VALUES (p_CustomerID, v_NewID, SYSDATE);

    ELSIF UPPER(p_Field) = 'FULLADDRESS' THEN
      UPDATE Customer_Address SET EndDate = SYSDATE WHERE CustomerID = p_CustomerID AND EndDate IS NULL;
      SELECT NVL(MAX(AddressID),0)+1 INTO v_NewID FROM FullAddresses;
      INSERT INTO FullAddresses VALUES (v_NewID, p_NewValue);
      INSERT INTO Customer_Address(CustomerID, AddressID, StartDate) VALUES (p_CustomerID, v_NewID, SYSDATE);

    ELSE
      DBMS_OUTPUT.PUT_LINE('Field ' || p_Field || ' not recognized.');
    END IF;

    DBMS_OUTPUT.PUT_LINE('Update completed for customer ' || p_CustomerID);
  END update_customer;

  ----------------------------------------------------------------
  -- CUSTOMER DELETE (hard delete of customer and all related associations)
  ----------------------------------------------------------------
  PROCEDURE delete_customer(p_CustomerID NUMBER) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE('Deleting customer ' || p_CustomerID);

    -- Delete main record
    UPDATE Customer SET RemoveTag = 'TRUE' WHERE CustomerID = p_CustomerID;

    DBMS_OUTPUT.PUT_LINE('Customer deleted.');
  END delete_customer;

  ----------------------------------------------------------------
  -- VEHICLE INSERT
  ----------------------------------------------------------------
  PROCEDURE insert_vehicle(
    p_CustomerID  NUMBER,
    p_Make        VARCHAR2,
    p_Year        NUMBER,
    p_Model       VARCHAR2,
    p_VIN         VARCHAR2,
    p_Plate       VARCHAR2
  ) IS
    v_VehID NUMBER;
    v_MKID  NUMBER;
    v_YRID  NUMBER;
    v_MDID  NUMBER;
    v_VNID  NUMBER;
    v_PLID  NUMBER;
  BEGIN
    DBMS_OUTPUT.PUT_LINE('Inserting new vehicle...');

    SELECT seq_vehicle_id.NEXTVAL INTO v_VehID FROM dual;
    INSERT INTO Vehicle(VehicleID, CustomerID) VALUES (v_VehID, p_CustomerID);

    -- Make
    SELECT NVL(MAX(MakeID),0)+1 INTO v_MKID FROM VehicleMakes;
    INSERT INTO VehicleMakes VALUES (v_MKID, p_Make);
    INSERT INTO Vehicle_Make(VehicleID, MakeID, StartDate) VALUES (v_VehID, v_MKID, SYSDATE);

    -- Year
    SELECT NVL(MAX(YearID),0)+1 INTO v_YRID FROM VehicleYears;
    INSERT INTO VehicleYears VALUES (v_YRID, p_Year);
    INSERT INTO Vehicle_Year(VehicleID, YearID, StartDate) VALUES (v_VehID, v_YRID, SYSDATE);

    -- Model
    SELECT NVL(MAX(ModelID),0)+1 INTO v_MDID FROM VehicleModels;
    INSERT INTO VehicleModels VALUES (v_MDID, p_Model);
    INSERT INTO Vehicle_Model(VehicleID, ModelID, StartDate) VALUES (v_VehID, v_MDID, SYSDATE);

    -- VIN
    SELECT NVL(MAX(VINID),0)+1 INTO v_VNID FROM VehicleVINs;
    INSERT INTO VehicleVINs VALUES (v_VNID, p_VIN);
    INSERT INTO Vehicle_VIN(VehicleID, VINID, StartDate) VALUES (v_VehID, v_VNID, SYSDATE);

    -- Plate
    SELECT NVL(MAX(PlateID),0)+1 INTO v_PLID FROM VehiclePlates;
    INSERT INTO VehiclePlates VALUES (v_PLID, p_Plate);
    INSERT INTO Vehicle_Plate(VehicleID, PlateID, StartDate) VALUES (v_VehID, v_PLID, SYSDATE);

    DBMS_OUTPUT.PUT_LINE('Vehicle inserted successfully. ID: ' || v_VehID);
  END insert_vehicle;

  ----------------------------------------------------------------
  -- VEHICLE UPDATE (one field at a time)
  ----------------------------------------------------------------
  PROCEDURE update_vehicle(
    p_VehicleID   NUMBER,
    p_Field       VARCHAR2,
    p_NewValue    VARCHAR2
  ) IS
    v_NewID NUMBER;
  BEGIN
    DBMS_OUTPUT.PUT_LINE('Updating vehicle ' || p_VehicleID || ', field ' || p_Field);

    IF UPPER(p_Field) = 'MAKE' THEN
      UPDATE Vehicle_Make SET EndDate = SYSDATE WHERE VehicleID = p_VehicleID AND EndDate IS NULL;
      SELECT NVL(MAX(MakeID),0)+1 INTO v_NewID FROM VehicleMakes;
      INSERT INTO VehicleMakes VALUES (v_NewID, p_NewValue);
      INSERT INTO Vehicle_Make(VehicleID, MakeID, StartDate) VALUES (p_VehicleID, v_NewID, SYSDATE);

    ELSIF UPPER(p_Field) = 'VEHICLEYEAR' THEN
      UPDATE Vehicle_Year SET EndDate = SYSDATE WHERE VehicleID = p_VehicleID AND EndDate IS NULL;
      SELECT NVL(MAX(YearID),0)+1 INTO v_NewID FROM VehicleYears;
      INSERT INTO VehicleYears VALUES (v_NewID, TO_NUMBER(p_NewValue));
      INSERT INTO Vehicle_Year(VehicleID, YearID, StartDate) VALUES (p_VehicleID, v_NewID, SYSDATE);

    ELSIF UPPER(p_Field) = 'MODEL' THEN
      UPDATE Vehicle_Model SET EndDate = SYSDATE WHERE VehicleID = p_VehicleID AND EndDate IS NULL;
      SELECT NVL(MAX(ModelID),0)+1 INTO v_NewID FROM VehicleModels;
      INSERT INTO VehicleModels VALUES (v_NewID, p_NewValue);
      INSERT INTO Vehicle_Model(VehicleID, ModelID, StartDate) VALUES (p_VehicleID, v_NewID, SYSDATE);

    ELSIF UPPER(p_Field) = 'VIN' THEN
      UPDATE Vehicle_VIN SET EndDate = SYSDATE WHERE VehicleID = p_VehicleID AND EndDate IS NULL;
      SELECT NVL(MAX(VINID),0)+1 INTO v_NewID FROM VehicleVINs;
      INSERT INTO VehicleVINs VALUES (v_NewID, p_NewValue);
      INSERT INTO Vehicle_VIN(VehicleID, VINID, StartDate) VALUES (p_VehicleID, v_NewID, SYSDATE);

    ELSIF UPPER(p_Field) = 'PLATE' THEN
      UPDATE Vehicle_Plate SET EndDate = SYSDATE WHERE VehicleID = p_VehicleID AND EndDate IS NULL;
      SELECT NVL(MAX(PlateID),0)+1 INTO v_NewID FROM VehiclePlates;
      INSERT INTO VehiclePlates VALUES (v_NewID, p_NewValue);
      INSERT INTO Vehicle_Plate(VehicleID, PlateID, StartDate) VALUES (p_VehicleID, v_NewID, SYSDATE);

    ELSE
      DBMS_OUTPUT.PUT_LINE('Field ' || p_Field || ' not recognized.');
    END IF;

    DBMS_OUTPUT.PUT_LINE('Update completed for vehicle ' || p_VehicleID);
  END update_vehicle;

  ----------------------------------------------------------------
  -- VEHICLE DELETE
  ----------------------------------------------------------------
  PROCEDURE delete_vehicle(p_VehicleID NUMBER) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE('Deleting vehicle ' || p_VehicleID);

    UPDATE Vehicle SET RemoveTag = 'TRUE'  WHERE VehicleID = p_VehicleID;

    DBMS_OUTPUT.PUT_LINE('Vehicle deleted.');
  END delete_vehicle;


  ----------------------------------------------------------------
  -- APPOINTMENT INSERT
  ----------------------------------------------------------------
PROCEDURE insert_appointment(
  p_CustomerID  NUMBER,
  p_VehicleID   NUMBER,
  p_Status      VARCHAR2,
  p_Date        DATE,
  p_Location    VARCHAR2,
  p_ServiceID   NUMBER
) IS
  v_ApptID     NUMBER;
  v_StatusID   NUMBER;
  v_DateID     NUMBER;
  v_LocationID NUMBER;
BEGIN
  -- Check or insert Status
  BEGIN
    SELECT StatusID INTO v_StatusID FROM AppointmentStatuses WHERE Status = p_Status;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      SELECT NVL(MAX(StatusID), 0) + 1 INTO v_StatusID FROM AppointmentStatuses;
      INSERT INTO AppointmentStatuses(StatusID, Status) VALUES (v_StatusID, p_Status);
  END;

  -- Check or insert Date
  BEGIN
    SELECT DateID INTO v_DateID FROM AppointmentDates WHERE ApptDate = p_Date;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      SELECT NVL(MAX(DateID), 0) + 1 INTO v_DateID FROM AppointmentDates;
      INSERT INTO AppointmentDates(DateID, ApptDate) VALUES (v_DateID, p_Date);
  END;

  -- Check or insert Location
  BEGIN
    SELECT LocationID INTO v_LocationID FROM AppointmentLocations WHERE Location = p_Location;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      SELECT NVL(MAX(LocationID), 0) + 1 INTO v_LocationID FROM AppointmentLocations;
      INSERT INTO AppointmentLocations(LocationID, Location) VALUES (v_LocationID, p_Location);
  END;

  -- Generate AppointmentID
  SELECT seq_appointment_id.NEXTVAL INTO v_ApptID FROM dual;

  -- Insert Appointment base record
  INSERT INTO Appointment(AppointmentID, CustomerID, VehicleID, ServiceID)
  VALUES (v_ApptID, p_CustomerID, p_VehicleID, p_ServiceID);

  -- Insert Appointment_Status
  INSERT INTO Appointment_Status(AppointmentID, StatusID, StartDate)
  VALUES (v_ApptID, v_StatusID, SYSDATE);

  -- Insert Appointment_Date
  INSERT INTO Appointment_Date(AppointmentID, DateID, StartDate)
  VALUES (v_ApptID, v_DateID, SYSDATE);

  -- Insert Appointment_Location
  INSERT INTO Appointment_Location(AppointmentID, LocationID, StartDate)
  VALUES (v_ApptID, v_LocationID, SYSDATE);

  DBMS_OUTPUT.PUT_LINE('Appointment inserted successfully. ID: ' || v_ApptID);
END insert_appointment;



  ----------------------------------------------------------------
  -- APPOINTMENT UPDATE (field-by-field)
  ----------------------------------------------------------------
  PROCEDURE update_appointment(
    p_AppointmentID NUMBER,
    p_Field         VARCHAR2,
    p_NewValue      VARCHAR2
  ) IS
    v_status_id    NUMBER;
    v_date_id      NUMBER;
    v_location_id  NUMBER;
  BEGIN
    IF UPPER(p_Field) = 'STATUS' THEN
      -- Close old status
      UPDATE Appointment_Status SET EndDate = SYSDATE WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

      -- Lookup new StatusID
      BEGIN
        SELECT StatusID INTO v_status_id FROM AppointmentStatuses WHERE Status = p_NewValue;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          RAISE_APPLICATION_ERROR(-20011, 'Invalid Status: ' || p_NewValue);
      END;

      INSERT INTO Appointment_Status(AppointmentID, StatusID, StartDate)
      VALUES (p_AppointmentID, v_status_id, SYSDATE);

    ELSIF UPPER(p_Field) = 'APPTDATE' THEN
      UPDATE Appointment_Date SET EndDate = SYSDATE WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

      BEGIN
        SELECT DateID INTO v_date_id FROM AppointmentDates WHERE ApptDate = TO_DATE(p_NewValue,'YYYY-MM-DD');
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          RAISE_APPLICATION_ERROR(-20012, 'Invalid Appointment Date: ' || p_NewValue);
      END;

      INSERT INTO Appointment_Date(AppointmentID, DateID, StartDate)
      VALUES (p_AppointmentID, v_date_id, SYSDATE);

    ELSIF UPPER(p_Field) = 'LOCATION' THEN
      UPDATE Appointment_Location SET EndDate = SYSDATE WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

      BEGIN
        SELECT LocationID INTO v_location_id FROM AppointmentLocations WHERE Location = p_NewValue;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          RAISE_APPLICATION_ERROR(-20013, 'Invalid Location: ' || p_NewValue);
      END;

      INSERT INTO Appointment_Location(AppointmentID, LocationID, StartDate)
      VALUES (p_AppointmentID, v_location_id, SYSDATE);

    ELSIF UPPER(p_Field) = 'CUSTOMERID' THEN
      UPDATE Appointment SET CustomerID = TO_NUMBER(p_NewValue) WHERE AppointmentID = p_AppointmentID;

    ELSIF UPPER(p_Field) = 'VEHICLEID' THEN
      UPDATE Appointment SET VehicleID = TO_NUMBER(p_NewValue) WHERE AppointmentID = p_AppointmentID;

    ELSE
      RAISE_APPLICATION_ERROR(-20020, 'Unknown field for update: ' || p_Field);
    END IF;
  END update_appointment;

  ----------------------------------------------------------------
  -- APPOINTMENT DELETE
  ----------------------------------------------------------------
  PROCEDURE delete_appointment(p_AppointmentID NUMBER) IS
  BEGIN
    UPDATE Appointment_Status SET EndDate = SYSDATE WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;
    UPDATE Appointment_Date SET EndDate = SYSDATE WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;
    UPDATE Appointment_Location SET EndDate = SYSDATE WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

    UPDATE Appointment SET RemoveTag = 'TRUE' WHERE AppointmentID = p_AppointmentID;
  END delete_appointment;

END SVC_HISTORY_PKG;
/

-- CUSTOMER_VIEW INSTEAD OF TRIGGER
CREATE OR REPLACE TRIGGER trg_customer_view_io
INSTEAD OF INSERT OR UPDATE OR DELETE ON Customer_View
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    -- Insert a new customer with all details
    SVC_HISTORY_PKG.insert_customer(
      :NEW.FirstName, 
      :NEW.LastName, 
      :NEW.DateOfBirth, 
      :NEW.Phone, 
      :NEW.Email, 
      :NEW.FullAddress
    );
    
  ELSIF UPDATING THEN
    -- Update changed fields only
    IF :NEW.FirstName IS NOT NULL AND :NEW.FirstName != :OLD.FirstName THEN
      SVC_HISTORY_PKG.update_customer(:OLD.CustomerID, 'FIRSTNAME', :NEW.FirstName);
    END IF;
    IF :NEW.LastName IS NOT NULL AND :NEW.LastName != :OLD.LastName THEN
      SVC_HISTORY_PKG.update_customer(:OLD.CustomerID, 'LASTNAME', :NEW.LastName);
    END IF;
    IF :NEW.DateOfBirth IS NOT NULL AND :NEW.DateOfBirth != :OLD.DateOfBirth THEN
      SVC_HISTORY_PKG.update_customer(:OLD.CustomerID, 'DATEOFBIRTH', TO_CHAR(:NEW.DateOfBirth,'YYYY-MM-DD'));
    END IF;
    IF :NEW.Phone IS NOT NULL AND :NEW.Phone != :OLD.Phone THEN
      SVC_HISTORY_PKG.update_customer(:OLD.CustomerID, 'PHONE', :NEW.Phone);
    END IF;
    IF :NEW.Email IS NOT NULL AND :NEW.Email != :OLD.Email THEN
      SVC_HISTORY_PKG.update_customer(:OLD.CustomerID, 'EMAIL', :NEW.Email);
    END IF;
    IF :NEW.FullAddress IS NOT NULL AND :NEW.FullAddress != :OLD.FullAddress THEN
      SVC_HISTORY_PKG.update_customer(:OLD.CustomerID, 'FULLADDRESS', :NEW.FullAddress);
    END IF;

  ELSIF DELETING THEN
    -- Delete customer record
    SVC_HISTORY_PKG.delete_customer(:OLD.CustomerID);
  END IF;
END;
/



-- VEHICLE_VIEW INSTEAD OF TRIGGER
CREATE OR REPLACE TRIGGER trg_vehicle_view_io
INSTEAD OF INSERT OR UPDATE OR DELETE ON Vehicle_View
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    -- Insert a new vehicle
    SVC_HISTORY_PKG.insert_vehicle(
      :NEW.CustomerID, 
      :NEW.Make, 
      :NEW.VehicleYear, 
      :NEW.Model, 
      :NEW.VIN, 
      :NEW.Plate
    );

  ELSIF UPDATING THEN
    -- Update changed fields only
    IF :NEW.Make IS NOT NULL AND :NEW.Make != :OLD.Make THEN
      SVC_HISTORY_PKG.update_vehicle(:OLD.VehicleID, 'MAKE', :NEW.Make);
    END IF;
    IF :NEW.VehicleYear IS NOT NULL AND :NEW.VehicleYear != :OLD.VehicleYear THEN
      SVC_HISTORY_PKG.update_vehicle(:OLD.VehicleID, 'VEHICLEYEAR', TO_CHAR(:NEW.VehicleYear));
    END IF;
    IF :NEW.Model IS NOT NULL AND :NEW.Model != :OLD.Model THEN
      SVC_HISTORY_PKG.update_vehicle(:OLD.VehicleID, 'MODEL', :NEW.Model);
    END IF;
    IF :NEW.VIN IS NOT NULL AND :NEW.VIN != :OLD.VIN THEN
      SVC_HISTORY_PKG.update_vehicle(:OLD.VehicleID, 'VIN', :NEW.VIN);
    END IF;
    IF :NEW.Plate IS NOT NULL AND :NEW.Plate != :OLD.Plate THEN
      SVC_HISTORY_PKG.update_vehicle(:OLD.VehicleID, 'PLATE', :NEW.Plate);
    END IF;

  ELSIF DELETING THEN
    -- Delete vehicle record
    SVC_HISTORY_PKG.delete_vehicle(:OLD.VehicleID);
  END IF;
END;
/

-- APPOINTMENT_VIEW INSTEAD OF TRIGGER
CREATE OR REPLACE TRIGGER trg_appointment_view_io
INSTEAD OF INSERT OR UPDATE OR DELETE ON Appointment_View
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    SVC_HISTORY_PKG.insert_appointment(
      :NEW.CustomerID,
      :NEW.VehicleID,
      :NEW.Status,
      :NEW.ApptDate,
      :NEW.Location,
      :NEW.ServiceID
    );

  ELSIF UPDATING THEN
    IF :NEW.Status IS NOT NULL AND :NEW.Status != :OLD.Status THEN
      SVC_HISTORY_PKG.update_appointment(:OLD.AppointmentID, 'STATUS', :NEW.Status);
    END IF;
    IF :NEW.ApptDate IS NOT NULL AND :NEW.ApptDate != :OLD.ApptDate THEN
      SVC_HISTORY_PKG.update_appointment(:OLD.AppointmentID, 'APPTDATE', TO_CHAR(:NEW.ApptDate, 'YYYY-MM-DD'));
    END IF;
    IF :NEW.Location IS NOT NULL AND :NEW.Location != :OLD.Location THEN
      SVC_HISTORY_PKG.update_appointment(:OLD.AppointmentID, 'LOCATION', :NEW.Location);
    END IF;
    IF :NEW.CustomerID IS NOT NULL AND :NEW.CustomerID != :OLD.CustomerID THEN
      SVC_HISTORY_PKG.update_appointment(:OLD.AppointmentID, 'CUSTOMERID', TO_CHAR(:NEW.CustomerID));
    END IF;
    IF :NEW.VehicleID IS NOT NULL AND :NEW.VehicleID != :OLD.VehicleID THEN
      SVC_HISTORY_PKG.update_appointment(:OLD.AppointmentID, 'VEHICLEID', TO_CHAR(:NEW.VehicleID));
    END IF;

  ELSIF DELETING THEN
    SVC_HISTORY_PKG.delete_appointment(:OLD.AppointmentID);
  END IF;
END;
/


BEGIN
  EXECUTE IMMEDIATE 'DROP SEQUENCE seq_enginetype_id';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE != -2289 THEN RAISE; END IF;
END;
/

BEGIN
  EXECUTE IMMEDIATE 'DROP SEQUENCE seq_batterytype_id';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE != -2289 THEN RAISE; END IF;
END;
/

BEGIN
  EXECUTE IMMEDIATE 'DROP SEQUENCE seq_tiretype_id';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE != -2289 THEN RAISE; END IF;
END;
/

BEGIN
  EXECUTE IMMEDIATE 'DROP SEQUENCE seq_othertype_id';
EXCEPTION WHEN OTHERS THEN
  IF SQLCODE != -2289 THEN RAISE; END IF;
END;
/

CREATE SEQUENCE seq_enginetype_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_batterytype_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_tiretype_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE seq_othertype_id START WITH 100 INCREMENT BY 1 NOCACHE NOCYCLE;



CREATE OR REPLACE PACKAGE SVC_SERVICE_PKG IS
  -- Engine service
  PROCEDURE insert_engine_service(p_AppointmentID NUMBER, p_EngineType VARCHAR2);
  PROCEDURE update_engine_service(p_AppointmentID NUMBER, p_EngineType VARCHAR2);
  PROCEDURE delete_engine_service(p_AppointmentID NUMBER);

  -- Battery service
  PROCEDURE insert_battery_service(p_AppointmentID NUMBER, p_BatteryType VARCHAR2);
  PROCEDURE update_battery_service(p_AppointmentID NUMBER, p_BatteryType VARCHAR2);
  PROCEDURE delete_battery_service(p_AppointmentID NUMBER);

  -- Tire service
  PROCEDURE insert_tire_service(p_AppointmentID NUMBER, p_TireType VARCHAR2);
  PROCEDURE update_tire_service(p_AppointmentID NUMBER, p_TireType VARCHAR2);
  PROCEDURE delete_tire_service(p_AppointmentID NUMBER);

  -- Other service
  PROCEDURE insert_other_service(p_AppointmentID NUMBER, p_OtherType VARCHAR2);
  PROCEDURE update_other_service(p_AppointmentID NUMBER, p_OtherType VARCHAR2);
  PROCEDURE delete_other_service(p_AppointmentID NUMBER);
END SVC_SERVICE_PKG;
/

CREATE OR REPLACE PACKAGE BODY SVC_SERVICE_PKG IS

  -- Helper function to get or insert EngineTypeID
  FUNCTION get_or_insert_enginetype(p_Type VARCHAR2) RETURN NUMBER IS
    v_id NUMBER;
  BEGIN
    SELECT EngineTypeID INTO v_id FROM EngineServiceTypes WHERE EngineType = p_Type;
    RETURN v_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_id := seq_enginetype_id.NEXTVAL;
      INSERT INTO EngineServiceTypes(EngineTypeID, EngineType) VALUES (v_id, p_Type);
      RETURN v_id;
  END;

  -- Helper function to get or insert BatteryTypeID
  FUNCTION get_or_insert_batterytype(p_Type VARCHAR2) RETURN NUMBER IS
    v_id NUMBER;
  BEGIN
    SELECT BatteryTypeID INTO v_id FROM BatteryTypes WHERE BatteryType = p_Type;
    RETURN v_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_id := seq_batterytype_id.NEXTVAL;
      INSERT INTO BatteryTypes(BatteryTypeID, BatteryType) VALUES (v_id, p_Type);
      RETURN v_id;
  END;

  -- Helper function to get or insert TireTypeID
  FUNCTION get_or_insert_tiretype(p_Type VARCHAR2) RETURN NUMBER IS
    v_id NUMBER;
  BEGIN
    SELECT TireTypeID INTO v_id FROM TireTypes WHERE TireType = p_Type;
    RETURN v_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_id := seq_tiretype_id.NEXTVAL;
      INSERT INTO TireTypes(TireTypeID, TireType) VALUES (v_id, p_Type);
      RETURN v_id;
  END;

  -- Helper function to get or insert OtherTypeID
  FUNCTION get_or_insert_othertype(p_Type VARCHAR2) RETURN NUMBER IS
    v_id NUMBER;
  BEGIN
    SELECT OtherTypeID INTO v_id FROM OtherServiceTypes WHERE OtherType = p_Type;
    RETURN v_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_id := seq_othertype_id.NEXTVAL;
      INSERT INTO OtherServiceTypes(OtherTypeID, OtherType) VALUES (v_id, p_Type);
      RETURN v_id;
  END;

  -- Engine service procedures

  PROCEDURE insert_engine_service(p_AppointmentID NUMBER, p_EngineType VARCHAR2) IS
    v_type_id NUMBER;
    v_count NUMBER;
  BEGIN
    v_type_id := get_or_insert_enginetype(p_EngineType);

    -- Insert EngineServiceDetailed if not exists
    SELECT COUNT(*) INTO v_count FROM EngineServiceDetailed WHERE AppointmentID = p_AppointmentID;
    IF v_count = 0 THEN
      INSERT INTO EngineServiceDetailed(AppointmentID) VALUES (p_AppointmentID);
    END IF;

    -- Close any open record
    UPDATE EngineService_EngineType
    SET EndDate = SYSDATE
    WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

    -- Insert new record
    INSERT INTO EngineService_EngineType(AppointmentID, EngineTypeID, StartDate)
    VALUES (p_AppointmentID, v_type_id, SYSDATE);
  END;

  PROCEDURE update_engine_service(p_AppointmentID NUMBER, p_EngineType VARCHAR2) IS
  BEGIN
    -- Same logic as insert to end old record and insert new one
    insert_engine_service(p_AppointmentID, p_EngineType);
  END;

  PROCEDURE delete_engine_service(p_AppointmentID NUMBER) IS
  BEGIN
    UPDATE EngineService_EngineType
    SET EndDate = SYSDATE
    WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

    DELETE FROM EngineServiceDetailed WHERE AppointmentID = p_AppointmentID;
  END;

  -- Battery service procedures

  PROCEDURE insert_battery_service(p_AppointmentID NUMBER, p_BatteryType VARCHAR2) IS
    v_type_id NUMBER;
    v_count NUMBER;
  BEGIN
    v_type_id := get_or_insert_batterytype(p_BatteryType);

    SELECT COUNT(*) INTO v_count FROM BatteryServiceDetailed WHERE AppointmentID = p_AppointmentID;
    IF v_count = 0 THEN
      INSERT INTO BatteryServiceDetailed(AppointmentID) VALUES (p_AppointmentID);
    END IF;

    UPDATE BatteryService_BatteryType
    SET EndDate = SYSDATE
    WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

    INSERT INTO BatteryService_BatteryType(AppointmentID, BatteryTypeID, StartDate)
    VALUES (p_AppointmentID, v_type_id, SYSDATE);
  END;

  PROCEDURE update_battery_service(p_AppointmentID NUMBER, p_BatteryType VARCHAR2) IS
  BEGIN
    insert_battery_service(p_AppointmentID, p_BatteryType);
  END;

  PROCEDURE delete_battery_service(p_AppointmentID NUMBER) IS
  BEGIN
    UPDATE BatteryService_BatteryType
    SET EndDate = SYSDATE
    WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

    DELETE FROM BatteryServiceDetailed WHERE AppointmentID = p_AppointmentID;
  END;

  -- Tire service procedures

  PROCEDURE insert_tire_service(p_AppointmentID NUMBER, p_TireType VARCHAR2) IS
    v_type_id NUMBER;
    v_count NUMBER;
  BEGIN
    v_type_id := get_or_insert_tiretype(p_TireType);

    SELECT COUNT(*) INTO v_count FROM TireServiceDetailed WHERE AppointmentID = p_AppointmentID;
    IF v_count = 0 THEN
      INSERT INTO TireServiceDetailed(AppointmentID) VALUES (p_AppointmentID);
    END IF;

    UPDATE TireService_TireType
    SET EndDate = SYSDATE
    WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

    INSERT INTO TireService_TireType(AppointmentID, TireTypeID, StartDate)
    VALUES (p_AppointmentID, v_type_id, SYSDATE);
  END;

  PROCEDURE update_tire_service(p_AppointmentID NUMBER, p_TireType VARCHAR2) IS
  BEGIN
    insert_tire_service(p_AppointmentID, p_TireType);
  END;

  PROCEDURE delete_tire_service(p_AppointmentID NUMBER) IS
  BEGIN
    UPDATE TireService_TireType
    SET EndDate = SYSDATE
    WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

    DELETE FROM TireServiceDetailed WHERE AppointmentID = p_AppointmentID;
  END;

  -- Other service procedures

  PROCEDURE insert_other_service(p_AppointmentID NUMBER, p_OtherType VARCHAR2) IS
    v_type_id NUMBER;
    v_count NUMBER;
  BEGIN
    v_type_id := get_or_insert_othertype(p_OtherType);

    SELECT COUNT(*) INTO v_count FROM OtherServiceDetailed WHERE AppointmentID = p_AppointmentID;
    IF v_count = 0 THEN
      INSERT INTO OtherServiceDetailed(AppointmentID) VALUES (p_AppointmentID);
    END IF;

    UPDATE OtherService_OtherType
    SET EndDate = SYSDATE
    WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

    INSERT INTO OtherService_OtherType(AppointmentID, OtherTypeID, StartDate)
    VALUES (p_AppointmentID, v_type_id, SYSDATE);
  END;

  PROCEDURE update_other_service(p_AppointmentID NUMBER, p_OtherType VARCHAR2) IS
  BEGIN
    insert_other_service(p_AppointmentID, p_OtherType);
  END;

  PROCEDURE delete_other_service(p_AppointmentID NUMBER) IS
  BEGIN
    UPDATE OtherService_OtherType
    SET EndDate = SYSDATE
    WHERE AppointmentID = p_AppointmentID AND EndDate IS NULL;

    DELETE FROM OtherServiceDetailed WHERE AppointmentID = p_AppointmentID;
  END;

END SVC_SERVICE_PKG;
/

-- EngineServiceDetailed_View trigger
CREATE OR REPLACE TRIGGER trg_engineservice_view_io
INSTEAD OF INSERT OR UPDATE OR DELETE ON EngineServiceDetailed_View
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    SVC_SERVICE_PKG.insert_engine_service(:NEW.AppointmentID, :NEW.EngineType);
  ELSIF UPDATING THEN
    SVC_SERVICE_PKG.update_engine_service(:OLD.AppointmentID, :NEW.EngineType);
  ELSIF DELETING THEN
    SVC_SERVICE_PKG.delete_engine_service(:OLD.AppointmentID);
  END IF;
END;
/

-- BatteryServiceDetailed_View trigger
CREATE OR REPLACE TRIGGER trg_batteryservice_view_io
INSTEAD OF INSERT OR UPDATE OR DELETE ON BatteryServiceDetailed_View
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    SVC_SERVICE_PKG.insert_battery_service(:NEW.AppointmentID, :NEW.BatteryType);
  ELSIF UPDATING THEN
    SVC_SERVICE_PKG.update_battery_service(:OLD.AppointmentID, :NEW.BatteryType);
  ELSIF DELETING THEN
    SVC_SERVICE_PKG.delete_battery_service(:OLD.AppointmentID);
  END IF;
END;
/

-- TireServiceDetailed_View trigger
CREATE OR REPLACE TRIGGER trg_tireservice_view_io
INSTEAD OF INSERT OR UPDATE OR DELETE ON TireServiceDetailed_View
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    SVC_SERVICE_PKG.insert_tire_service(:NEW.AppointmentID, :NEW.TireType);
  ELSIF UPDATING THEN
    SVC_SERVICE_PKG.update_tire_service(:OLD.AppointmentID, :NEW.TireType);
  ELSIF DELETING THEN
    SVC_SERVICE_PKG.delete_tire_service(:OLD.AppointmentID);
  END IF;
END;
/

-- OtherServiceDetailed_View trigger
CREATE OR REPLACE TRIGGER trg_otherservice_view_io
INSTEAD OF INSERT OR UPDATE OR DELETE ON OtherServiceDetailed_View
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    SVC_SERVICE_PKG.insert_other_service(:NEW.AppointmentID, :NEW.OtherType);
  ELSIF UPDATING THEN
    SVC_SERVICE_PKG.update_other_service(:OLD.AppointmentID, :NEW.OtherType);
  ELSIF DELETING THEN
    SVC_SERVICE_PKG.delete_other_service(:OLD.AppointmentID);
  END IF;
END;
/


ALTER PACKAGE SVC_HISTORY_PKG COMPILE BODY;
SHOW ERRORS PACKAGE BODY SVC_HISTORY_PKG;

ALTER TRIGGER trg_appointment_view_io COMPILE;
SHOW ERRORS TRIGGER trg_appointment_view_io;




SELECT * FROM APPOINTMENTSTATUSES;



INSERT INTO Customer_View (
  FirstName,
  LastName,
  DateOfBirth,
  Phone,
  Email,
  FullAddress
) VALUES (
  'Alice',
  'Smith',
  TO_DATE('1990-05-15', 'YYYY-MM-DD'),
  '555-1234',
  'alice.smith@example.com',
  '123 Maple St, Springfield'
);

INSERT INTO Vehicle_View (
  CustomerID,
  Make,
  VehicleYear,
  Model,
  VIN,
  Plate
) VALUES (
  100,           -- existing CustomerID
  'Honda',
  2018,
  'Civic',
  '2HGFG3B59FH511111',
  'ABC1234'
);
INSERT INTO Appointment_View (
  CustomerID,
  VehicleID,
  ServiceID,
  Status,
  ApptDate,
  Location
) VALUES (
  100,
  100,
  1,
  'Scheduled',
  TO_DATE('2025-08-10', 'YYYY-MM-DD'),
  'Main Branch'
);

SELECT * FROM EngineServiceTypes;

-- Insert into EngineServiceDetailed_View
INSERT INTO EngineServiceDetailed_View (AppointmentID, EngineType)
VALUES (100, 'V6');

select * FROM APPOINTMENT_VIEW;

select * FROM CUSTOMER_VIEW;

select * FROM VEHICLE_VIEW;
select * From OTHERSERVICEDETAILED_VIEW;

select * From ENGINESERVICEDETAILED_VIEW;



COMMIT;

SHOW ERRORS TRIGGER trg_engineservice_view_io

select * From TIRESERVICEDETAILED_VIEW;
